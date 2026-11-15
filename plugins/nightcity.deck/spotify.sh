#!/bin/bash
# Spotify for the radio tab.
#   spotify.sh search <terms>   prints {"items":[...]} or {"error":"setup"|"failed"}
#   spotify.sh play <uri>       plays a spotify: URI in the desktop app, starting it if needed
#   spotify.sh queue <uri>      adds a track to the queue; prints {"ok":true} or {"error":"setup"|"login"|"premium"|"nodevice"|"failed"}
#   spotify.sh queued           prints {"items":[...]} with what plays next, or an error like queue's
#   spotify.sh liked <uri>      prints {"liked":true|false} or an error like queue's
#   spotify.sh like|unlike <uri>  adds the track to Liked Songs or removes it; prints like queue
#   spotify.sh login            links a Spotify account in the browser, which queueing and liking need
#   spotify.sh lyrics <artist> <title> <album> <seconds>
#                               prints {"synced","plain","instrumental"} from LRCLIB, or {"error":"none"|"failed"}
# Search and queueing need a free Spotify developer app; its Client ID and Client Secret go in
# ~/.config/omarchy/spotify.env as SPOTIFY_CLIENT_ID=... and SPOTIFY_CLIENT_SECRET=...
set -u
umask 077

creds=$HOME/.config/omarchy/spotify.env
cache=${XDG_RUNTIME_DIR:-/tmp}/nightcity-spotify-token
# Queueing and liking act on the user's account, so they need their token, not the app's.
refresh_file=$HOME/.local/state/night-city-omarchy/spotify-refresh
scope_file=$HOME/.local/state/night-city-omarchy/spotify-scope
scopes="user-modify-playback-state user-read-playback-state user-library-modify user-library-read"
user_cache=${XDG_RUNTIME_DIR:-/tmp}/nightcity-spotify-user-token
redirect=http://127.0.0.1:8888/callback

load_creds() {
  SPOTIFY_CLIENT_ID="" SPOTIFY_CLIENT_SECRET=""
  # shellcheck source=/dev/null
  [[ -f $creds ]] && . "$creds"
  [[ -n $SPOTIFY_CLIENT_ID && -n $SPOTIFY_CLIENT_SECRET ]]
}

notify() { notify-send -a "Night City" "$1" "$2" 2>/dev/null || true; }

fresh() { [[ -s $1 ]] && (($(date +%s) - $(stat -c %Y "$1") < 3300)); }

token() {
  # Tokens last an hour; take a fresh one a little before that.
  if fresh "$cache"; then
    cat "$cache"
    return
  fi
  curl -sf -m 6 -u "$SPOTIFY_CLIENT_ID:$SPOTIFY_CLIENT_SECRET" -d grant_type=client_credentials \
    https://accounts.spotify.com/api/token | jq -r '.access_token // empty' >"$cache.tmp" &&
    [[ -s $cache.tmp ]] && mv "$cache.tmp" "$cache" && cat "$cache"
}

search() {
  if ! load_creds; then
    echo '{"error":"setup"}'
    return
  fi
  local access query
  access=$(token) || access=""
  query=$(jq -rn --arg q "$1" '$q|@uri')
  [[ -n $access ]] && curl -sf -m 6 -H "Authorization: Bearer $access" \
    "https://api.spotify.com/v1/search?type=track,artist,album,playlist&limit=5&q=$query" |
    jq -c '
      def art: ((.[1] // .[0]).url // "");
      def big: (.[0].url // "");
      { items: (
        [(.tracks.items // [])[] | select(.) | { type: "track", name, uri, url: .external_urls.spotify,
          detail: ([.artists[].name] | join(", ")), album: .album.name, year: (.album.release_date // "")[0:4],
          duration: .duration_ms, explicit, thumb: (.album.images | art), image: (.album.images | big) }]
        + [(.artists.items // [])[] | select(.) | { type: "artist", name, uri, url: .external_urls.spotify,
          detail: "Artist", genres: ((.genres // [])[0:3] | join(", ")), followers: (.followers.total // null),
          thumb: ((.images // []) | art), image: ((.images // []) | big) }]
        + [(.albums.items // [])[] | select(.) | { type: "album", name, uri, url: .external_urls.spotify,
          detail: ([.artists[].name] | join(", ")), year: (.release_date // "")[0:4], tracks: .total_tracks,
          thumb: (.images | art), image: (.images | big) }]
        + [(.playlists.items // [])[] | select(.) | { type: "playlist", name, uri, url: .external_urls.spotify,
          detail: ("By " + (.owner.display_name // "Spotify")), tracks: (.tracks.total // null),
          thumb: ((.images // []) | art), image: ((.images // []) | big) }]
      ) }' ||
    echo '{"error":"failed"}'
}

play() {
  if busctl --user list 2>/dev/null | grep -q '^org\.mpris\.MediaPlayer2\.spotify '; then
    dbus-send --session --type=method_call --dest=org.mpris.MediaPlayer2.spotify /org/mpris/MediaPlayer2 \
      org.mpris.MediaPlayer2.Player.OpenUri "string:$1"
  elif command -v spotify >/dev/null; then
    uwsm-app -- spotify --uri="$1"
  else
    local kind=${1#spotify:} id=${1##*:}
    xdg-open "https://open.spotify.com/${kind%%:*}/$id"
  fi
}

# Stores the refresh token from a token response and caches its access token.
keep_tokens() {
  local refresh access
  refresh=$(jq -r '.refresh_token // empty' <<<"$1")
  access=$(jq -r '.access_token // empty' <<<"$1")
  [[ -n $access ]] || return 1
  if [[ -n $refresh ]]; then
    mkdir -p "${refresh_file%/*}"
    printf '%s' "$refresh" >"$refresh_file"
    jq -r '.scope // empty' <<<"$1" >"$scope_file"
  fi
  printf '%s' "$access" >"$user_cache"
}

# Prints the user's access token. Returns 2 when Spotify revoked the link.
user_token() {
  if fresh "$user_cache"; then
    cat "$user_cache"
    return
  fi
  local reply code
  reply=$(curl -s -m 6 -w '\n%{http_code}' -u "$SPOTIFY_CLIENT_ID:$SPOTIFY_CLIENT_SECRET" \
    -d grant_type=refresh_token --data-urlencode "refresh_token=$(cat "$refresh_file")" \
    https://accounts.spotify.com/api/token) || return 1
  code=${reply##*$'\n'}
  if [[ $code == 400 ]]; then
    rm -f "$refresh_file"
    return 2
  fi
  [[ $code == 200 ]] && keep_tokens "${reply%$'\n'*}" && cat "$user_cache"
}

login() {
  if ! load_creds; then
    notify "SPOTIFY NOT SET UP" "Add your developer app's keys to ~/.config/omarchy/spotify.env first."
    return 1
  fi
  local state code reply
  state=$(head -c 16 /dev/urandom | od -An -tx1 | tr -d ' \n')
  xdg-open "https://accounts.spotify.com/authorize?response_type=code&client_id=$SPOTIFY_CLIENT_ID&scope=$(jq -rn --arg s "$scopes" '$s|@uri')&state=$state&redirect_uri=$(jq -rn --arg u "$redirect" '$u|@uri')" >/dev/null 2>&1 &
  # One-shot listener for Spotify's redirect; gives up after three minutes.
  code=$(python3 -I - "$state" <<'PY'
import http.server, sys, time, urllib.parse

want, result = sys.argv[1], {}

class Callback(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        url = urllib.parse.urlparse(self.path)
        query = urllib.parse.parse_qs(url.query)
        mine = url.path == "/callback" and query.get("state", [""])[0] == want
        ok = mine and "code" in query
        # A refusal ends the wait; a stray request with another state does not.
        if mine:
            result["code"] = query["code"][0] if ok else ""
        self.send_response(200 if ok else 400)
        self.send_header("Content-Type", "text/plain; charset=utf-8")
        self.end_headers()
        self.wfile.write(b"Night City is linked to Spotify. You can close this tab." if ok
                         else b"Spotify did not link. Close this tab and try again from the deck.")

    def log_message(self, *args):
        pass

server = http.server.HTTPServer(("127.0.0.1", 8888), Callback)
server.timeout = 5
deadline = time.time() + 180
while "code" not in result and time.time() < deadline:
    server.handle_request()
print(result.get("code", ""))
PY
  ) || code=""
  if [[ -n $code ]] && reply=$(curl -sf -m 8 -u "$SPOTIFY_CLIENT_ID:$SPOTIFY_CLIENT_SECRET" \
    -d grant_type=authorization_code --data-urlencode "code=$code" --data-urlencode "redirect_uri=$redirect" \
    https://accounts.spotify.com/api/token) && keep_tokens "$reply" && [[ -s $refresh_file ]]; then
    notify "SPOTIFY LINKED" "Queue tracks with Shift+Enter in the radio's search, and like them with the heart."
  else
    notify "SPOTIFY DID NOT LINK" "Check that your app's redirect URI is $redirect, then try again."
    return 1
  fi
}

# Calls the Web API as the user: account <method> <path?query>. Prints the reply body,
# or a {"error":...} line and returns 1.
account() {
  if ! load_creds; then
    echo '{"error":"setup"}'
    return 1
  fi
  local granted scope
  granted=" $(cat "$scope_file" 2>/dev/null) "
  if [[ ! -s $refresh_file ]]; then
    echo '{"error":"login"}'
    return 1
  fi
  # A link made by an older version lacks newer scopes, so it is made again.
  for scope in $scopes; do
    if [[ $granted != *" $scope "* ]]; then
      echo '{"error":"login"}'
      return 1
    fi
  done
  local access reply status
  access=$(user_token)
  case $? in
    0) ;;
    2) echo '{"error":"login"}'; return 1 ;;
    *) echo '{"error":"failed"}'; return 1 ;;
  esac
  reply=$(curl -s -m 6 -w '\n%{http_code}' -X "$1" -H "Authorization: Bearer $access" -H "Content-Length: 0" \
    "https://api.spotify.com/v1/$2") || { echo '{"error":"failed"}'; return 1; }
  status=${reply##*$'\n'}
  case $status in
    2??) printf '%s' "${reply%$'\n'*}" ;;
    401) rm -f "$user_cache" "$refresh_file"; echo '{"error":"login"}'; return 1 ;;
    403) echo '{"error":"premium"}'; return 1 ;;
    404) echo '{"error":"nodevice"}'; return 1 ;;
    *) echo '{"error":"failed"}'; return 1 ;;
  esac
}

uri_param() { jq -rn --arg u "$1" '$u|@uri'; }

queue() {
  local out
  out=$(account POST "me/player/queue?uri=$(uri_param "$1")") || { echo "$out"; return; }
  echo '{"ok":true}'
}

queued() {
  local body
  body=$(account GET "me/player/queue") || { echo "$body"; return; }
  jq -c '{ items: [(.queue // [])[] | select(.) | { name, uri, duration: .duration_ms,
    detail: (if .type == "episode" then (.show.name // "Podcast") else ([.artists[]?.name] | join(", ")) end),
    thumb: (((.album.images // .images // []) | (.[-1] // .[0]).url) // "") }] }' <<<"$body" 2>/dev/null ||
    echo '{"error":"failed"}'
}

liked() {
  local body
  body=$(account GET "me/library/contains?uris=$(uri_param "$1")") || { echo "$body"; return; }
  jq -c '{liked: (.[0] == true)}' <<<"$body" 2>/dev/null || echo '{"error":"failed"}'
}

library() {
  local out
  out=$(account "$1" "me/library?uris=$(uri_param "$2")") || { echo "$out"; return; }
  echo '{"ok":true}'
}

lyrics() {
  local agent="night-city-omarchy (https://github.com/TudorG03/cyberpunk-omarchy-theme)" found
  # The exact lookup needs the length within two seconds; the search is looser.
  if ! found=$(curl -sf -m 6 -A "$agent" -G https://lrclib.net/api/get --data-urlencode "artist_name=$1" \
    --data-urlencode "track_name=$2" --data-urlencode "album_name=$3" --data-urlencode "duration=$4"); then
    found=$(curl -sf -m 6 -A "$agent" -G https://lrclib.net/api/search --data-urlencode "artist_name=$1" \
      --data-urlencode "track_name=$2") || { echo '{"error":"failed"}'; return; }
    found=$(jq -c 'map(select(.syncedLyrics or .plainLyrics or .instrumental)) | (map(select(.syncedLyrics))[0] // .[0]) // empty' <<<"$found")
  fi
  if [[ -n $found ]]; then
    jq -c '{synced: (.syncedLyrics // ""), plain: (.plainLyrics // ""), instrumental: (.instrumental // false)}' <<<"$found"
  else
    echo '{"error":"none"}'
  fi
}

case ${1:-} in
  search) search "${2:-}" ;;
  play) play "${2:-}" ;;
  queue) queue "${2:-}" ;;
  queued) queued ;;
  liked) liked "${2:-}" ;;
  like) library PUT "${2:-}" ;;
  unlike) library DELETE "${2:-}" ;;
  login) login ;;
  lyrics) lyrics "${2:-}" "${3:-}" "${4:-}" "${5:-0}" ;;
  *) echo "usage: spotify.sh search <terms> | play <uri> | queue <uri> | queued | liked|like|unlike <uri> | login | lyrics <artist> <title> <album> <seconds>" >&2; exit 2 ;;
esac

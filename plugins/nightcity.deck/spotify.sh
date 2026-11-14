#!/bin/bash
# Spotify for the radio tab.
#   spotify.sh search <terms>   prints {"items":[...]} or {"error":"setup"|"failed"}
#   spotify.sh play <uri>       plays a spotify: URI in the desktop app, starting it if needed
# Search needs a free Spotify developer app; its Client ID and Client Secret go in
# ~/.config/omarchy/spotify.env as SPOTIFY_CLIENT_ID=... and SPOTIFY_CLIENT_SECRET=...
set -u
umask 077

creds=$HOME/.config/omarchy/spotify.env
cache=${XDG_RUNTIME_DIR:-/tmp}/nightcity-spotify-token

token() {
  # Tokens last an hour; take a fresh one a little before that.
  if [[ -s $cache ]] && (($(date +%s) - $(stat -c %Y "$cache") < 3300)); then
    cat "$cache"
    return
  fi
  curl -sf -m 6 -u "$SPOTIFY_CLIENT_ID:$SPOTIFY_CLIENT_SECRET" -d grant_type=client_credentials \
    https://accounts.spotify.com/api/token | jq -r '.access_token // empty' >"$cache.tmp" &&
    [[ -s $cache.tmp ]] && mv "$cache.tmp" "$cache" && cat "$cache"
}

search() {
  SPOTIFY_CLIENT_ID="" SPOTIFY_CLIENT_SECRET=""
  # shellcheck source=/dev/null
  [[ -f $creds ]] && . "$creds"
  if [[ -z $SPOTIFY_CLIENT_ID || -z $SPOTIFY_CLIENT_SECRET ]]; then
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

case ${1:-} in
  search) search "${2:-}" ;;
  play) play "${2:-}" ;;
  *) echo "usage: spotify.sh search <terms> | play <uri>" >&2; exit 2 ;;
esac

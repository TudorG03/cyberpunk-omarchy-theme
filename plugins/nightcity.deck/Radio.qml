import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import qs.Commons
import "../nightcity-kit"
import "../nightcity-kit/Stations.js" as Stations

// RADIO: what's playing, as the car radio screen. Cover, station, seekable
// progress, transport, shuffle and loop, and every running player as a station.
// Typing opens the request line: Spotify search, Enter plays the pick and
// Shift+Enter queues a track. While Spotify plays, Ctrl+L shows synced lyrics
// the heart adds the song to Liked Songs and the queue button lists what plays next.
Item {
  id: r
  property var deck: null
  Pal { id: pal }

  readonly property string terms: deck ? deck.term : ""
  readonly property bool searching: terms !== ""
  readonly property bool wantsHorizontal: !searching
  readonly property string placeholder: "RADIO  //  TYPE TO REQUEST A SONG ON SPOTIFY   ↵ PLAY/PAUSE   ← → TRACK   ↑ ↓ STATION"
  readonly property var hints: searching
    ? [["↵", "PLAY"], ["SHIFT ↵", "QUEUE"], ["↑ ↓", "SELECT"], ["CTRL ↵", "OPEN ON THE WEB"], ["ESC", "BACK TO RADIO"]]
    : [["↵", "PLAY / PAUSE"], ["← →", "PREV / NEXT"], ["↑ ↓", "STATION"], ["CTRL ← →", "SEEK 10S"]]
      .concat(onSpotify ? [["CTRL L", "LYRICS"], ["CTRL Q", "UP NEXT"]] : []).concat([["~", "REQUEST"]])

  readonly property var players: Mpris.players ? Mpris.players.values.filter(function(p) { return p.trackTitle || p.isPlaying }) : []
  property int chosen: -1
  readonly property var player: {
    if (chosen >= 0 && chosen < players.length) return players[chosen]
    for (var i = 0; i < players.length; i++) if (players[i].isPlaying) return players[i]
    return players.length ? players[0] : null
  }
  readonly property int playerIndex: players.indexOf(player)
  readonly property bool playing: player !== null && player.isPlaying
  readonly property string station: player ? Stations.forName(player.identity || player.desktopEntry || "") : "--"

  // MPRIS position only updates when asked; lyrics need it often.
  Timer {
    interval: r.showLyrics ? 200 : 500
    running: r.visible && r.playing
    repeat: true
    onTriggered: if (r.player) r.player.positionChanged()
  }

  function time(s) {
    s = Math.max(0, Math.floor(s || 0))
    var m = Math.floor(s / 60), sec = s % 60
    return m + ":" + (sec < 10 ? "0" : "") + sec
  }

  function move(dx, dy) {
    if (searching) { pick(dy); return }
    if (!player) return
    if (dy !== 0 && players.length > 1) { chosen = Math.max(0, Math.min(players.length - 1, playerIndex + dy)); return }
    if (dx > 0 && player.canGoNext) player.next()
    if (dx < 0 && player.canGoPrevious) player.previous()
  }
  function activate(alt) {
    if (searching) { request(alt); return }
    if (player && player.canTogglePlaying) player.togglePlaying()
  }

  // Ctrl+arrows seek; the deck routes plain arrows to move().
  function seek(delta) { if (player && player.canSeek) player.seek(delta) }

  Connections {
    target: r.deck
    function onOpenedChanged() { if (r.deck.opened) r.chosen = -1 }
  }

  // ------------------------------------------------------- request line
  readonly property string script: Qt.resolvedUrl("spotify.sh").toString().replace("file://", "")
  readonly property var kinds: ({ track: "TRACKS", artist: "ARTISTS", album: "ALBUMS", playlist: "PLAYLISTS" })
  property var answer: null
  property int sel: 0

  onTermsChanged: {
    sel = 0
    if (searching) lookupDelay.restart()
  }
  Timer {
    id: lookupDelay
    interval: 280
    onTriggered: if (r.searching) lookup.fetch(r.terms)
  }
  Process {
    id: lookup
    property string key: ""
    function fetch(text) {
      running = false
      key = text
      command = [r.script, "search", text]
      running = true
    }
    stdout: StdioCollector {
      onStreamFinished: {
        var parsed = null
        try { parsed = JSON.parse(text) } catch (e) {}
        r.answer = parsed && parsed.items ? { key: lookup.key, items: parsed.items }
          : { key: lookup.key, error: parsed && parsed.error ? parsed.error : "failed" }
      }
    }
  }

  // Header rows between the kinds; only results are selectable.
  readonly property var rows: {
    if (!searching) return []
    var found = answer && answer.key === terms ? answer : null
    var out = []
    if (!found) out.push({ kind: "status", title: "SCANNING FREQUENCIES…" })
    else if (found.error === "setup") out.push({ kind: "setup", title: "LINK A SPOTIFY DEVELOPER APP", url: "https://developer.spotify.com/dashboard" })
    else if (found.error) out.push({ kind: "status", title: "NO CARRIER  //  SPOTIFY DID NOT ANSWER" })
    else {
      var last = ""
      found.items.forEach(function(item) {
        if (item.type !== last) { out.push({ kind: "header", title: kinds[item.type] }); last = item.type }
        out.push({ kind: "result", item: item })
      })
      if (found.items.length === 0) out.push({ kind: "status", title: "DEAD AIR  //  NOTHING MATCHES" })
    }
    out.push({ kind: "app", title: "SEARCH “" + terms + "” IN SPOTIFY", uri: "spotify:search:" + encodeURIComponent(terms) })
    return out
  }
  readonly property var selectable: rows.map(function(row, i) { return row.kind === "header" || row.kind === "status" ? -1 : i }).filter(function(i) { return i >= 0 })
  readonly property int selRow: selectable.length ? selectable[Math.min(sel, selectable.length - 1)] : -1
  readonly property var current: selRow >= 0 ? rows[selRow] : null
  onRowsChanged: if (selectable && sel >= selectable.length) sel = 0

  function pick(dy) {
    if (!selectable.length) return
    sel = Math.max(0, Math.min(selectable.length - 1, sel + dy))
    results.positionViewAtIndex(selRow, ListView.Contain)
  }

  function webUrl(row) {
    if (row.kind === "result") return row.item.url || ""
    if (row.kind === "app") return "https://open.spotify.com/search/" + encodeURIComponent(terms)
    return row.url || ""
  }

  function request(alt) {
    var row = current
    if (!row) return
    if (row.kind === "setup" || alt) {
      var url = webUrl(row)
      if (url) deck.dismiss(function() { Quickshell.execDetached(["xdg-open", url]) })
      return
    }
    Quickshell.execDetached([script, "play", row.kind === "result" ? row.item.uri : row.uri])
    deck.sfx("blip")
    chosen = -1
    deck.setQuery("")
  }

  // Spotify's queue takes tracks only, and needs the user's account linked.
  function queue() {
    var row = current
    if (!row || row.kind !== "result" || row.item.type !== "track") return
    queuer.name = row.item.name
    queuer.command = [script, "queue", row.item.uri]
    queuer.running = true
  }
  Process {
    id: queuer
    property string name: ""
    stdout: StdioCollector {
      onStreamFinished: {
        if (!r.accountDone(text, "The track was not queued.")) return
        r.notify("QUEUED", queuer.name)
        if (r.pane === "queue") queueDelay.restart()
      }
    }
  }
  function notify(title, body) { deck.run(["notify-send", "-a", "Night City", "-t", "2400", title, body]) }

  // Reads an account reply: true on success, otherwise says what went wrong. A missing
  // or outdated link closes the deck and opens the Spotify login in the browser.
  function accountDone(text, failed) {
    var parsed = null
    try { parsed = JSON.parse(text) } catch (e) {}
    var error = parsed && parsed.ok ? "" : (parsed && parsed.error ? parsed.error : "failed")
    if (!error) { deck.sfx("blip"); return true }
    if (error === "login") { linkAccount(); return false }
    var says = {
      setup: ["SPOTIFY NOT SET UP", "Add your developer app's keys to ~/.config/omarchy/spotify.env."],
      premium: ["NEEDS SPOTIFY PREMIUM", "Spotify only allows this for Premium accounts."],
      nodevice: ["NOTHING IS PLAYING ON SPOTIFY", "Start playback in Spotify, then try again."]
    }[error] || ["SPOTIFY DID NOT ANSWER", failed]
    notify(says[0], says[1])
    return false
  }

  function linkAccount() {
    deck.dismiss(function() {
      r.notify("LINK YOUR SPOTIFY ACCOUNT", "Log in in the browser, then try again.")
      Quickshell.execDetached([r.script, "login"])
    })
  }

  // -------------------------------------------------------------- liking
  readonly property string trackUri: {
    if (!onSpotify || !player.metadata) return ""
    var id = /open\.spotify\.com\/track\/([A-Za-z0-9]+)/.exec(String(player.metadata["xesam:url"] || ""))
    return id ? "spotify:track:" + id[1] : ""
  }
  property var likedState: null
  // true, false, or null while unknown or unlinked.
  readonly property var liked: likedState && likedState.uri === trackUri ? likedState.liked : null

  onTrackUriChanged: if (visible && trackUri) likedDelay.restart()
  onVisibleChanged: if (visible && trackUri && liked === null) likedDelay.restart()
  Timer {
    id: likedDelay
    interval: 400
    onTriggered: {
      likedCheck.uri = r.trackUri
      likedCheck.command = [r.script, "liked", r.trackUri]
      likedCheck.running = true
    }
  }
  Process {
    id: likedCheck
    property string uri: ""
    stdout: StdioCollector {
      onStreamFinished: {
        var parsed = null
        try { parsed = JSON.parse(text) } catch (e) {}
        if (parsed && typeof parsed.liked === "boolean") r.likedState = { uri: likedCheck.uri, liked: parsed.liked }
      }
    }
  }

  function toggleLike() {
    if (!trackUri || liker.running) return
    liker.uri = trackUri
    liker.adding = liked !== true
    liker.name = String(player.trackTitle || "")
    liker.command = [script, liker.adding ? "like" : "unlike", trackUri]
    liker.running = true
  }
  Process {
    id: liker
    property string uri: ""
    property string name: ""
    property bool adding: true
    stdout: StdioCollector {
      onStreamFinished: {
        if (!r.accountDone(text, "Liked Songs did not change.")) return
        r.likedState = { uri: liker.uri, liked: liker.adding }
        r.notify(liker.adding ? "ADDED TO LIKED SONGS" : "REMOVED FROM LIKED SONGS", liker.name)
      }
    }
  }

  // ------------------------------------------------------------- lyrics
  readonly property bool onSpotify: player !== null && ((player.identity || "") + " " + (player.desktopEntry || "")).toLowerCase().indexOf("spotify") >= 0
  // The side pane: "" for the stations, "lyrics" or "queue".
  property string pane: ""
  readonly property bool lyricsOn: pane === "lyrics"
  readonly property bool showLyrics: lyricsOn && onSpotify && !searching
  readonly property bool showQueue: pane === "queue" && onSpotify && !searching
  readonly property string song: onSpotify ? [player.trackArtist, player.trackTitle, player.trackAlbum].join("\u0001") : ""
  property var lyrics: null
  readonly property bool lyricsReady: lyrics !== null && lyrics.key === song
  readonly property var lyricLines: lyricsReady && lyrics.lines ? lyrics.lines : []
  readonly property bool lyricsSynced: lyricLines.length > 0 && lyricLines[0].t >= 0
  readonly property int lyricIndex: {
    if (!lyricsSynced || !player) return -1
    var at = player.position + 0.25, found = -1
    for (var i = 0; i < lyricLines.length && lyricLines[i].t <= at; i++) found = i
    return found
  }

  function toggleLyrics() { if (onSpotify) pane = lyricsOn ? "" : "lyrics" }
  function toggleQueue() { if (onSpotify) pane = pane === "queue" ? "" : "queue" }

  // Metadata lands a field at a time, so wait for it to settle.
  onSongChanged: {
    if (showLyrics) lyricsDelay.restart()
    if (showQueue) queueDelay.restart()
  }
  onShowLyricsChanged: if (showLyrics && !lyricsReady) lyricsDelay.restart()
  Timer {
    id: lyricsDelay
    interval: 400
    onTriggered: {
      if (!r.showLyrics || r.lyricsReady || !r.player.trackTitle) return
      lyricist.key = r.song
      lyricist.command = [r.script, "lyrics", String(r.player.trackArtist || ""), String(r.player.trackTitle || ""),
        String(r.player.trackAlbum || ""), String(Math.round(r.player.length || 0))]
      lyricist.running = true
    }
  }
  Process {
    id: lyricist
    property string key: ""
    stdout: StdioCollector {
      onStreamFinished: {
        var parsed = null
        try { parsed = JSON.parse(text) } catch (e) {}
        var out = { key: lyricist.key, lines: [] }
        if (!parsed || parsed.error) out.error = parsed && parsed.error === "none" ? "none" : "failed"
        else if (parsed.synced) out.lines = r.parseLrc(parsed.synced)
        else if (parsed.plain) out.lines = parsed.plain.split("\n").map(function(line) { return { t: -1, text: line } })
        else if (parsed.instrumental) out.error = "instrumental"
        else out.error = "none"
        r.lyrics = out
      }
    }
  }

  // "[01:02.34] words" lines, a line may carry several stamps.
  function parseLrc(text) {
    var out = []
    text.split("\n").forEach(function(line) {
      var stamp = /\[(\d+):(\d+(?:\.\d+)?)\]/g, m, times = [], end = 0
      while ((m = stamp.exec(line)) !== null) { times.push(Number(m[1]) * 60 + Number(m[2])); end = stamp.lastIndex }
      var words = line.substring(end).trim()
      times.forEach(function(t) { out.push({ t: t, text: words }) })
    })
    return out.sort(function(a, b) { return a.t - b.t })
  }

  // -------------------------------------------------------------- up next
  property var upNext: null

  onShowQueueChanged: if (showQueue) { upNext = null; queueDelay.restart() }
  Timer {
    id: queueDelay
    interval: 600
    onTriggered: if (r.showQueue && !upNextFetch.running) upNextFetch.running = true
  }
  Process {
    id: upNextFetch
    command: [r.script, "queued"]
    stdout: StdioCollector {
      onStreamFinished: {
        var parsed = null
        try { parsed = JSON.parse(text) } catch (e) {}
        r.upNext = parsed && parsed.items ? { items: parsed.items } : { error: parsed && parsed.error ? parsed.error : "failed" }
      }
    }
  }

  function count(n) { return Number(n).toLocaleString(Qt.locale("en_US"), "f", 0) }

  Item {
    visible: r.searching
    anchors.fill: parent

    ListView {
      id: results
      width: parent.width - card.width - 48
      height: parent.height
      clip: true
      model: r.rows
      boundsBehavior: Flickable.StopAtBounds
      delegate: Item {
        id: row
        required property var modelData
        required property int index
        readonly property bool chosen: index === r.selRow
        readonly property bool pickable: modelData.kind !== "header" && modelData.kind !== "status"
        width: results.width
        height: modelData.kind === "header" ? 46 : (modelData.kind === "result" ? 72 : 60)

        // Section header.
        Item {
          visible: row.modelData.kind === "header"
          anchors.fill: parent
          Label { y: 16; text: row.modelData.title || ""; color: pal.red; font.weight: Font.Bold; font.pixelSize: 17; font.letterSpacing: 4 }
          Rectangle { y: parent.height - 6; width: parent.width; height: 1; color: pal.redLine }
        }

        Label {
          visible: row.modelData.kind === "status"
          anchors.verticalCenter: parent.verticalCenter
          text: row.modelData.title || ""
          color: pal.redDim
          font.pixelSize: 20
          font.letterSpacing: 4
        }

        Item {
          visible: row.pickable
          y: 4
          width: parent.width
          height: parent.height - 8
          Chamfer {
            anchors.fill: parent
            cut: 10
            fill: row.chosen ? Qt.rgba(1, 0.38, 0.345, 0.12) : Qt.rgba(0.06, 0.05, 0.07, 0.8)
            stroke: row.chosen ? pal.cyan : (rowMouse.containsMouse ? pal.red : pal.redFaint)
          }
          Rectangle {
            id: thumb
            x: 10
            anchors.verticalCenter: parent.verticalCenter
            width: parent.height - 16; height: width
            color: pal.redDeep
            Label {
              anchors.centerIn: parent
              visible: thumbImage.status !== Image.Ready
              text: row.modelData.kind === "result" ? "♪" : (row.modelData.kind === "setup" ? "!" : "⌕")
              color: pal.red
              font.pixelSize: 22
            }
            Image {
              id: thumbImage
              anchors.fill: parent
              source: row.modelData.kind === "result" ? (row.modelData.item.thumb || "") : ""
              fillMode: Image.PreserveAspectCrop
              asynchronous: true
              sourceSize: Qt.size(128, 128)
            }
            Rectangle { anchors.fill: parent; color: "transparent"; border.color: row.chosen ? pal.cyan : pal.redLine; radius: row.modelData.kind === "result" && row.modelData.item.type === "artist" ? width / 2 : 0 }
          }
          Column {
            anchors.left: thumb.right
            anchors.leftMargin: 16
            anchors.right: tail.left
            anchors.rightMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            spacing: 0
            Label {
              width: parent.width
              text: row.modelData.kind === "result" ? row.modelData.item.name : (row.modelData.title || "")
              color: row.chosen ? pal.text : Qt.rgba(0.925, 0.894, 0.855, 0.86)
              font.weight: Font.Bold
              font.pixelSize: 19
            }
            Caption {
              width: parent.width
              visible: text !== ""
              text: row.modelData.kind === "result" ? row.modelData.item.detail
                : (row.modelData.kind === "setup" ? "ONE-TIME  //  ↵ OPENS THE SPOTIFY DASHBOARD" : "OPENS THE SPOTIFY APP")
              color: row.chosen ? pal.cyan : pal.redDim
              font.letterSpacing: 1.5
            }
          }
          Caption {
            id: tail
            anchors.right: parent.right
            anchors.rightMargin: 18
            anchors.verticalCenter: parent.verticalCenter
            text: row.modelData.kind !== "result" ? "" : (row.modelData.item.duration ? r.time(row.modelData.item.duration / 1000)
              : (row.modelData.item.year || (row.modelData.item.tracks ? row.modelData.item.tracks + " TRACKS" : "")))
            color: pal.textDim
          }
          MouseArea {
            id: rowMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: r.sel = r.selectable.indexOf(row.index)
            onClicked: r.request(false)
          }
        }
      }
    }

    // Shard card for the pick: cover, name and what it is.
    Surface {
      id: card
      anchors.right: parent.right
      width: Math.min(560, parent.width * 0.36)
      height: Math.min(parent.height, cardBody.implicitHeight + 52)
      visible: r.current !== null
      accent: pal.cyan

      Column {
        id: cardBody
        x: 28; y: 28
        width: parent.width - 56
        spacing: 14

        readonly property var item: r.current && r.current.kind === "result" ? r.current.item : null

        Item {
          width: parent.width
          height: Math.min(width, 380)
          Rectangle { anchors.fill: parent; color: pal.redDeep }
          Label {
            anchors.centerIn: parent
            visible: cardArt.status !== Image.Ready
            text: cardBody.item ? "♪" : (r.current && r.current.kind === "setup" ? "NO LINK" : "SPOTIFY")
            color: pal.red
            font.weight: Font.Bold
            font.pixelSize: 54
            font.letterSpacing: 4
          }
          Image {
            id: cardArt
            anchors.centerIn: parent
            width: Math.min(parent.width, parent.height); height: width
            source: cardBody.item ? (cardBody.item.image || cardBody.item.thumb || "") : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize: Qt.size(640, 640)
          }
          Rectangle { anchors.fill: parent; color: "transparent"; border.color: pal.redLine }
        }
        Column {
          width: parent.width
          spacing: 2
          Caption {
            text: cardBody.item ? (cardBody.item.type.toUpperCase() + (cardBody.item.explicit ? "  //  EXPLICIT" : ""))
              : (r.current && r.current.kind === "setup" ? "SETUP" : "SPOTIFY APP")
            color: pal.cyan
            font.pixelSize: 12
          }
          Label {
            width: parent.width
            text: cardBody.item ? cardBody.item.name : (r.current ? r.current.title : "")
            font.weight: Font.Bold
            font.pixelSize: 28
            wrapMode: Text.Wrap
            maximumLineCount: 2
          }
          Label { width: parent.width; visible: !!cardBody.item; text: cardBody.item ? cardBody.item.detail : ""; color: pal.red; font.pixelSize: 18 }
        }
        Rectangle { width: parent.width; height: 1; color: pal.redLine }
        Label {
          width: parent.width
          visible: r.current !== null && r.current.kind === "setup"
          wrapMode: Text.Wrap
          color: pal.textDim
          font.pixelSize: 15
          text: "1. Create an app on the Spotify developer dashboard (any name, redirect URI http://127.0.0.1:8888/callback, Web API ticked).\n" +
            "2. Put its keys in ~/.config/omarchy/spotify.env:\n    SPOTIFY_CLIENT_ID=…\n    SPOTIFY_CLIENT_SECRET=…\n\nUntil then, the last row searches inside the Spotify app."
        }
        Repeater {
          model: {
            var it = cardBody.item
            if (!it) return []
            var meta = []
            if (it.album) meta.push(["ALBUM", it.album])
            if (it.year) meta.push(["RELEASED", it.year])
            if (it.duration) meta.push(["LENGTH", r.time(it.duration / 1000)])
            if (it.tracks) meta.push(["TRACKS", String(it.tracks)])
            if (it.genres) meta.push(["GENRES", it.genres])
            if (it.followers) meta.push(["FOLLOWERS", r.count(it.followers)])
            meta.push(["TUNES TO", Stations.forName("Spotify")])
            return meta
          }
          Item {
            required property var modelData
            width: cardBody.width
            height: 18
            Caption { text: modelData[0] }
            Caption { anchors.right: parent.right; width: parent.width * 0.65; horizontalAlignment: Text.AlignRight; elide: Text.ElideRight; text: modelData[1]; color: pal.text; font.letterSpacing: 0.6; font.capitalization: Font.MixedCase }
          }
        }
        Rectangle { width: parent.width; height: 1; color: pal.redLine }
        Row {
          spacing: 8
          KeyHint { key: "↵" }
          Caption {
            anchors.verticalCenter: parent.verticalCenter
            color: pal.red
            text: r.current && r.current.kind === "setup" ? "OPEN THE DASHBOARD" : (cardBody.item && cardBody.item.type !== "track" ? "PLAY " + cardBody.item.type.toUpperCase() : "PLAY")
          }
          Item { width: 18; height: 1 }
          KeyHint { key: "SHIFT ↵"; visible: !!cardBody.item && cardBody.item.type === "track" }
          Caption { anchors.verticalCenter: parent.verticalCenter; visible: !!cardBody.item && cardBody.item.type === "track"; text: "QUEUE" }
          Item { width: 18; height: 1; visible: !!cardBody.item && cardBody.item.type === "track" }
          KeyHint { key: "CTRL ↵"; visible: r.current !== null && r.current.kind !== "setup" }
          Caption { anchors.verticalCenter: parent.verticalCenter; visible: r.current !== null && r.current.kind !== "setup"; text: "OPEN ON THE WEB" }
        }
      }
    }
  }

  Label {
    visible: r.player === null && !r.searching
    anchors.centerIn: parent
    text: "NO SIGNAL  //  TYPE TO REQUEST A SONG"
    color: pal.redDim
    font.pixelSize: 26
    font.letterSpacing: 5
  }

  Item {
    visible: r.player !== null && !r.searching
    anchors.fill: parent

    // Cover.
    Item {
      id: art
      width: Math.min(parent.height, 560)
      height: width
      Rectangle { anchors.fill: parent; color: pal.redDeep }
      Label {
        anchors.centerIn: parent
        visible: cover.status !== Image.Ready
        text: r.station.split(" ")[0]
        color: pal.red
        font.weight: Font.Bold
        font.pixelSize: 96
      }
      Image {
        id: cover
        anchors.fill: parent
        source: r.player && r.player.trackArtUrl ? r.player.trackArtUrl : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize: Qt.size(1120, 1120)
      }
      Rectangle { anchors.fill: parent; color: "transparent"; border.color: pal.redLine }
      // Corner brackets.
      Repeater {
        model: 4
        Item {
          required property int index
          x: index % 2 ? art.width - 22 : -6
          y: index >= 2 ? art.height - 22 : -6
          width: 28; height: 28
          Rectangle { x: parent.index % 2 ? 26 : 0; width: 2; height: 28; color: pal.red }
          Rectangle { y: parent.index >= 2 ? 26 : 0; width: 28; height: 2; color: pal.red }
        }
      }
    }

    // Track.
    Column {
      id: info
      anchors.left: art.right
      anchors.leftMargin: 56
      anchors.right: r.showLyrics ? lyricPane.left : (r.showQueue ? queuePane.left : stations.left)
      anchors.rightMargin: 48
      spacing: 10

      Row {
        spacing: 12
        Rectangle { width: 10; height: 10; radius: 5; anchors.verticalCenter: parent.verticalCenter; color: r.playing ? pal.red : pal.redDim
          SequentialAnimation on opacity { running: r.playing; loops: Animation.Infinite; NumberAnimation { to: 0.3; duration: 600 } NumberAnimation { to: 1; duration: 600 } } }
        Caption { text: (r.playing ? "ON AIR  //  " : "PAUSED  //  ") + r.station; color: r.playing ? pal.red : pal.redDim; font.pixelSize: 14; font.letterSpacing: 3 }
      }
      Label {
        width: parent.width
        text: r.player ? String(r.player.trackTitle || "").toUpperCase() : ""
        font.weight: Font.Bold
        font.pixelSize: 64
        fontSizeMode: Text.HorizontalFit
        minimumPixelSize: 30
      }
      Label { width: parent.width; text: r.player ? String(r.player.trackArtist || "") : ""; color: pal.red; font.pixelSize: 28 }
      Label { width: parent.width; visible: text !== ""; text: r.player ? String(r.player.trackAlbum || "") : ""; color: pal.textDim; font.pixelSize: 20 }

      Item { width: 1; height: 26 }

      // Spectrum.
      Row {
        id: spectrum
        height: 80
        spacing: 4
        Repeater {
          model: 48
          Item {
            required property int index
            property real level: 0.1
            width: (info.width - 47 * 4) / 48
            height: spectrum.height
            Rectangle {
              anchors.bottom: parent.bottom
              width: parent.width
              height: Math.max(2, parent.height * parent.level)
              color: parent.level > 0.85 ? pal.yellow : pal.red
              opacity: 0.35 + parent.level * 0.65
              Behavior on height { NumberAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic } }
            }
            Timer {
              interval: 110 + (index % 7) * 17
              running: r.visible && r.playing
              repeat: true
              // Bass-heavy shape with noise on top.
              onTriggered: parent.level = Math.min(1, (0.25 + 0.6 * Math.exp(-parent.index / 14)) * (0.4 + Math.random() * 0.8))
            }
          }
        }
      }

      // Progress.
      Item {
        width: parent.width
        height: 40
        visible: r.player && r.player.lengthSupported && r.player.length > 0
        Rectangle { id: track; y: 8; width: parent.width; height: 4; color: pal.redDeep }
        Rectangle { y: 8; width: track.width * Math.min(1, r.player ? r.player.position / Math.max(1, r.player.length) : 0); height: 4; color: pal.red }
        Rectangle {
          x: track.width * Math.min(1, r.player ? r.player.position / Math.max(1, r.player.length) : 0) - 2
          y: 2; width: 4; height: 16; color: pal.cyan
        }
        Caption { y: 22; text: r.player ? r.time(r.player.position) : ""; color: pal.text }
        Caption { y: 22; anchors.right: parent.right; text: r.player ? r.time(r.player.length) : "" }
        MouseArea {
          anchors.fill: parent
          enabled: r.player && r.player.canSeek
          cursorShape: Qt.PointingHandCursor
          onClicked: function(mouse) { r.player.position = r.player.length * mouse.x / width }
        }
      }

      // Transport.
      Row {
        spacing: 12
        Repeater {
          model: [
            { glyph: "󰒟", label: "SHUFFLE", on: r.player && r.player.shuffle, show: r.player && r.player.shuffleSupported, act: function() { r.player.shuffle = !r.player.shuffle } },
            { glyph: "󰒮", label: "PREV", show: true, act: function() { if (r.player.canGoPrevious) r.player.previous() } },
            { glyph: r.playing ? "󰏤" : "󰐊", label: r.playing ? "PAUSE" : "PLAY", big: true, show: true, act: function() { r.activate(false) } },
            { glyph: "󰒭", label: "NEXT", show: true, act: function() { if (r.player.canGoNext) r.player.next() } },
            { glyph: "󰑖", label: "LOOP", on: r.player && r.player.loopState !== MprisLoopState.None, show: r.player && r.player.loopSupported,
              act: function() { r.player.loopState = r.player.loopState === MprisLoopState.None ? MprisLoopState.Playlist : (r.player.loopState === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None) } },
            { glyph: "󰍰", label: "LYRICS", on: r.lyricsOn, show: r.onSpotify, act: function() { r.toggleLyrics() } },
            { glyph: "󰲸", label: "QUEUE", on: r.pane === "queue", show: r.onSpotify, act: function() { r.toggleQueue() } },
            { glyph: r.liked === true ? "󰋑" : "󰋕", label: "LIKE", on: r.liked === true, show: r.trackUri !== "", act: function() { r.toggleLike() } }
          ]
          Item {
            required property var modelData
            visible: !!modelData.show
            width: modelData.big ? 86 : 64
            height: 56
            Chamfer {
              anchors.fill: parent
              cut: 10
              fill: modelData.big ? pal.red : (modelData.on ? pal.redFaint : (b.containsMouse ? pal.redFaint : "transparent"))
              stroke: modelData.big ? pal.red : (modelData.on ? pal.red : pal.redLine)
            }
            Text {
              anchors.centerIn: parent
              textFormat: Text.PlainText
              renderType: Text.NativeRendering
              text: modelData.glyph
              color: modelData.big ? pal.ink : (modelData.on ? pal.cyan : pal.red)
              font.family: "monospace"
              font.pixelSize: modelData.big ? 28 : 22
            }
            MouseArea { id: b; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: modelData.act() }
          }
        }
      }
    }

    // Stations: every running player.
    Column {
      id: stations
      visible: !r.showLyrics && !r.showQueue
      anchors.right: parent.right
      width: 420
      spacing: 8
      Label { text: "STATIONS"; color: pal.red; font.weight: Font.Bold; font.pixelSize: 22; font.letterSpacing: 4 }
      Rectangle { width: parent.width; height: 1; color: pal.redLine }
      Item { width: 1; height: 6 }
      Repeater {
        model: r.players
        Item {
          id: stn
          required property var modelData
          required property int index
          readonly property bool tuned: modelData === r.player
          width: stations.width
          height: 64
          Chamfer {
            anchors.fill: parent
            cut: 10
            fill: stn.tuned ? Qt.rgba(1, 0.38, 0.345, 0.1) : Qt.rgba(0.06, 0.05, 0.07, 0.8)
            stroke: stn.tuned ? pal.cyan : pal.redFaint
          }
          Column {
            x: 20
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 40
            spacing: 1
            Caption { text: Stations.forName(stn.modelData.identity || stn.modelData.desktopEntry || "") + (stn.modelData.isPlaying ? "  //  ON AIR" : ""); color: stn.tuned ? pal.cyan : pal.red }
            Label { width: parent.width; text: (stn.modelData.trackArtist ? stn.modelData.trackArtist + "  //  " : "") + (stn.modelData.trackTitle || ""); font.pixelSize: 15 }
          }
          MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: r.chosen = stn.index }
        }
      }
    }

    // Lyrics: in place of the stations, the sung line lit and held a third of the way down.
    Item {
      id: lyricPane
      visible: r.showLyrics
      anchors.right: parent.right
      width: 620
      height: parent.height

      Label { id: lyricHead; text: "LYRICS"; color: pal.red; font.weight: Font.Bold; font.pixelSize: 22; font.letterSpacing: 4 }
      Caption {
        anchors.right: parent.right
        anchors.verticalCenter: lyricHead.verticalCenter
        text: r.lyricsSynced ? "SYNCED  //  LRCLIB" : "LRCLIB"
        visible: r.lyricLines.length > 0
      }
      Rectangle { id: lyricRule; y: lyricHead.height + 8; width: parent.width; height: 1; color: pal.redLine }

      ListView {
        id: lyricList
        y: lyricRule.y + 20
        width: parent.width
        height: parent.height - y
        clip: true
        model: r.lyricLines
        currentIndex: r.lyricIndex
        interactive: !r.lyricsSynced
        boundsBehavior: Flickable.StopAtBounds
        highlightRangeMode: r.lyricsSynced ? ListView.StrictlyEnforceRange : ListView.NoHighlightRange
        preferredHighlightBegin: height * 0.3
        preferredHighlightEnd: height * 0.3 + 48
        highlightMoveDuration: Style.duration(360)
        delegate: Label {
          required property var modelData
          required property int index
          readonly property bool sung: index === r.lyricIndex
          width: lyricList.width
          topPadding: 7
          bottomPadding: 7
          wrapMode: Text.Wrap
          text: modelData.text || "♪"
          font.pixelSize: 24
          font.weight: sung ? Font.Bold : Font.Normal
          color: sung ? pal.cyan : (r.lyricsSynced && index < r.lyricIndex ? pal.redDim : pal.text)
          opacity: !r.lyricsSynced || sung ? 1 : Math.max(0.35, 0.85 - Math.abs(index - r.lyricIndex) * 0.08)
          Behavior on color { ColorAnimation { duration: Style.duration(200) } }
        }
      }

      Label {
        visible: r.lyricLines.length === 0
        anchors.centerIn: parent
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        text: !r.lyricsReady ? "SCANNING THE BROADCAST…"
          : ({ instrumental: "INSTRUMENTAL  //  NO WORDS", none: "NO LYRICS ON FILE", failed: "NO CARRIER  //  LRCLIB DID NOT ANSWER" })[r.lyrics.error] || "NO LYRICS ON FILE"
        color: pal.redDim
        font.pixelSize: 20
        font.letterSpacing: 4
      }
    }

    // Up next: Spotify's queue, in place of the stations.
    Item {
      id: queuePane
      visible: r.showQueue
      anchors.right: parent.right
      width: 620
      height: parent.height

      readonly property var items: r.upNext && r.upNext.items ? r.upNext.items : []

      Label { id: queueHead; text: "UP NEXT"; color: pal.red; font.weight: Font.Bold; font.pixelSize: 22; font.letterSpacing: 4 }
      Caption {
        anchors.right: parent.right
        anchors.verticalCenter: queueHead.verticalCenter
        visible: queuePane.items.length > 0
        text: queuePane.items.length + (queuePane.items.length === 1 ? " TRACK" : " TRACKS")
      }
      Rectangle { id: queueRule; y: queueHead.height + 8; width: parent.width; height: 1; color: pal.redLine }

      ListView {
        id: queueList
        y: queueRule.y + 14
        width: parent.width
        height: parent.height - y
        clip: true
        spacing: 6
        boundsBehavior: Flickable.StopAtBounds
        model: queuePane.items
        delegate: Item {
          id: next
          required property var modelData
          required property int index
          width: queueList.width
          height: 60
          Chamfer { anchors.fill: parent; cut: 10; fill: Qt.rgba(0.06, 0.05, 0.07, 0.8); stroke: next.index === 0 ? pal.cyan : pal.redFaint }
          Rectangle {
            id: nextThumb
            x: 8
            anchors.verticalCenter: parent.verticalCenter
            width: 44; height: 44
            color: pal.redDeep
            Label { anchors.centerIn: parent; visible: nextArt.status !== Image.Ready; text: "♪"; color: pal.red; font.pixelSize: 18 }
            Image { id: nextArt; anchors.fill: parent; source: next.modelData.thumb || ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(88, 88) }
          }
          Column {
            anchors.left: nextThumb.right
            anchors.leftMargin: 14
            anchors.right: nextTime.left
            anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            Label { width: parent.width; elide: Text.ElideRight; text: next.modelData.name || ""; font.weight: Font.Bold; font.pixelSize: 17; color: next.index === 0 ? pal.text : Qt.rgba(0.925, 0.894, 0.855, 0.86) }
            Caption { width: parent.width; elide: Text.ElideRight; text: next.modelData.detail || ""; color: next.index === 0 ? pal.cyan : pal.redDim; font.letterSpacing: 1.5 }
          }
          Caption {
            id: nextTime
            anchors.right: parent.right
            anchors.rightMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            text: next.modelData.duration ? r.time(next.modelData.duration / 1000) : ""
            color: pal.textDim
          }
        }
      }

      Label {
        id: queueStatus
        visible: queuePane.items.length === 0
        anchors.centerIn: parent
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        text: !r.upNext ? "SCANNING THE BROADCAST…"
          : (r.upNext.items ? "NOTHING QUEUED  //  SHIFT ↵ IN SEARCH ADDS ONE"
          : ({ login: "LINK YOUR SPOTIFY ACCOUNT  //  CLICK TO LOG IN", premium: "THE QUEUE NEEDS SPOTIFY PREMIUM",
               setup: "SPOTIFY NOT SET UP  //  SEE HELP", nodevice: "NOTHING IS PLAYING ON SPOTIFY" })[r.upNext.error]
            || "NO CARRIER  //  SPOTIFY DID NOT ANSWER")
        color: pal.redDim
        font.pixelSize: 20
        font.letterSpacing: 4
        MouseArea {
          anchors.fill: parent
          enabled: !!r.upNext && r.upNext.error === "login"
          cursorShape: Qt.PointingHandCursor
          onClicked: r.linkAccount()
        }
      }
    }
  }
}

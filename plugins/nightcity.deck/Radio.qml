import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import qs.Commons
import "../nightcity-kit"
import "../nightcity-kit/Stations.js" as Stations

// RADIO: what's playing, as the car radio screen. Cover, station, seekable
// progress, transport, shuffle and loop, and every running player as a station.
// Typing opens the request line: Spotify search, Enter plays the pick.
Item {
  id: r
  property var deck: null
  Pal { id: pal }

  readonly property string terms: deck ? deck.term : ""
  readonly property bool searching: terms !== ""
  readonly property bool wantsHorizontal: !searching
  readonly property string placeholder: "RADIO  //  TYPE TO REQUEST A SONG ON SPOTIFY   ↵ PLAY/PAUSE   ← → TRACK   ↑ ↓ STATION"
  readonly property var hints: searching
    ? [["↵", "PLAY"], ["↑ ↓", "SELECT"], ["CTRL ↵", "OPEN ON THE WEB"], ["ESC", "BACK TO RADIO"]]
    : [["↵", "PLAY / PAUSE"], ["← →", "PREV / NEXT"], ["↑ ↓", "STATION"], ["CTRL ← →", "SEEK 10S"], ["~", "REQUEST"]]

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

  // MPRIS position only updates when asked.
  Timer {
    interval: 500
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
      anchors.right: stations.left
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
              act: function() { r.player.loopState = r.player.loopState === MprisLoopState.None ? MprisLoopState.Playlist : (r.player.loopState === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None) } }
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
  }
}

import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import qs.Commons
import "../nightcity-kit"
import "../nightcity-kit/Stations.js" as Stations

// RADIO: what's playing, as the car radio screen. Cover, station, seekable
// progress, transport, shuffle and loop, and every running player as a station.
Item {
  id: r
  property var deck: null
  Pal { id: pal }

  readonly property bool wantsHorizontal: true
  readonly property string placeholder: "RADIO  //  ↵ PLAY/PAUSE   ← → TRACK   ↑ ↓ STATION"
  readonly property var hints: [["↵", "PLAY / PAUSE"], ["← →", "PREV / NEXT"], ["↑ ↓", "STATION"], ["CTRL ← →", "SEEK 10S"]]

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
    if (!player) return
    if (dy !== 0 && players.length > 1) { chosen = Math.max(0, Math.min(players.length - 1, playerIndex + dy)); return }
    if (dx > 0 && player.canGoNext) player.next()
    if (dx < 0 && player.canGoPrevious) player.previous()
  }
  function activate(alt) { if (player && player.canTogglePlaying) player.togglePlaying() }

  // Ctrl+arrows seek; the deck routes plain arrows to move().
  function seek(delta) { if (player && player.canSeek) player.seek(delta) }

  Connections {
    target: r.deck
    function onOpenedChanged() { if (r.deck.opened) r.chosen = -1 }
  }

  Label {
    visible: r.player === null
    anchors.centerIn: parent
    text: "NO SIGNAL  //  START SOME MUSIC"
    color: pal.redDim
    font.pixelSize: 26
    font.letterSpacing: 5
  }

  Item {
    visible: r.player !== null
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

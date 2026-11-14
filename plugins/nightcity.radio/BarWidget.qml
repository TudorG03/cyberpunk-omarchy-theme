import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Wayland
import qs.Commons
import qs.Ui
import "../nightcity-kit"

// Now playing as a car radio: Night City station, artist // title, an
// equalizer that moves while it plays, and a card when the track changes.
BarWidget {
  id: root
  moduleName: "nightcity.radio"

  Pal { id: pal }

  readonly property var players: Mpris.players ? Mpris.players.values : []
  readonly property var player: {
    var fallback = null
    for (var i = 0; i < players.length; i++) {
      var p = players[i]
      if (!p.trackTitle) continue
      if (p.isPlaying) return p
      if (!fallback) fallback = p
    }
    return fallback
  }
  readonly property bool playing: player !== null && player.isPlaying
  readonly property string identity: player ? String(player.identity || player.desktopEntry || "PLAYER") : ""

  // Each player tunes to one of Night City's stations, picked by its name so it stays put.
  readonly property var stations: [
    "88.9 PACIFIC DREAMS", "89.3 RADIO VEXELSTROM", "89.7 GROWL FM", "91.9 ROYAL BLUE RADIO",
    "92.9 NIGHT FM", "95.2 SAMIZDAT RADIO", "96.1 RITUAL FM", "98.7 BODY HEAT RADIO",
    "99.9 IMPULSE", "101.9 THE DIRGE", "103.5 RADIO PEBKAC", "107.3 MORRO ROCK RADIO"
  ]
  function stationFor(name) {
    var h = 0
    for (var i = 0; i < name.length; i++) h = (h * 31 + name.charCodeAt(i)) % 9973
    return stations[h % stations.length]
  }

  readonly property string station: stationFor(identity)
  readonly property string track: player ? ((player.trackArtist ? player.trackArtist + "  //  " : "") + (player.trackTitle || "")) : ""

  visible: player !== null && !vertical
  implicitWidth: visible ? info.implicitWidth + eq.width + 30 : 0
  implicitHeight: barSize

  Row {
    id: eq
    x: 10
    anchors.verticalCenter: parent.verticalCenter
    spacing: 2
    width: 4 * 2 + 3 * 2
    height: 16
    Repeater {
      model: 4
      Rectangle {
        required property int index
        property real level: 0.25
        anchors.bottom: parent.bottom
        width: 2
        height: 3 + level * 13
        color: root.playing ? pal.red : pal.redDim
        Timer {
          interval: 120 + index * 31
          running: root.playing
          repeat: true
          onTriggered: parent.level = 0.15 + Math.random() * 0.85
        }
        Behavior on height { NumberAnimation { duration: Style.duration(110); easing.type: Easing.OutCubic } }
      }
    }
  }

  Column {
    id: info
    anchors.left: eq.right
    anchors.leftMargin: 10
    anchors.verticalCenter: parent.verticalCenter
    spacing: -2

    Caption {
      text: root.station
      color: root.playing ? pal.red : pal.redDim
      font.pixelSize: 10
    }
    Label {
      id: label
      width: Math.min(implicitWidth, 360)
      text: root.track
      opacity: root.playing ? 1 : 0.6
      font.pixelSize: 14
    }
  }

  MouseArea {
    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    cursorShape: Qt.PointingHandCursor
    onClicked: function(mouse) {
      if (!root.player) return
      if (mouse.button === Qt.RightButton && root.player.canGoNext) root.player.next()
      else if (mouse.button === Qt.MiddleButton && root.player.canGoPrevious) root.player.previous()
      else if (root.player.canTogglePlaying) root.player.togglePlaying()
    }
    onWheel: function(wheel) {
      if (!root.player) return
      if (wheel.angleDelta.y < 0 && root.player.canGoNext) root.player.next()
      else if (wheel.angleDelta.y > 0 && root.player.canGoPrevious) root.player.previous()
    }
    onEntered: if (root.bar) root.bar.showTooltip(root, root.identity.toUpperCase() + "  //  CLICK PLAY/PAUSE  //  RIGHT NEXT  //  MIDDLE PREVIOUS")
    onExited: if (root.bar) root.bar.hideTooltip(root)
  }

  // Track change card, bottom right, like the car radio announcing a song.
  property string lastTrack: ""
  property bool toastShown: false
  onTrackChanged: {
    if (root.track !== "" && root.lastTrack !== "" && root.track !== root.lastTrack && root.playing) {
      toastShown = true
      toastTimer.restart()
    }
    root.lastTrack = root.track
  }
  Timer { id: toastTimer; interval: 5000; onTriggered: root.toastShown = false }

  PanelWindow {
    screen: root.QsWindow.window ? root.QsWindow.window.screen : null
    visible: root.toastShown || !toast.gone
    anchors { bottom: true; right: true }
    margins { bottom: 28; right: 28 }
    implicitWidth: 480
    implicitHeight: 136
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "nightcity-radio"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region {}

    Surface {
      id: toast
      shown: root.toastShown
      anchors.fill: parent
      anchors.margins: 16
      notchRight: false
      transformOrigin: Item.BottomRight

      Item {
        id: art
        x: 12; y: 12
        width: parent.height - 24
        height: width
        Rectangle { anchors.fill: parent; color: pal.redDeep }
        Label {
          anchors.centerIn: parent
          visible: cover.status !== Image.Ready
          text: root.station.split(" ")[0]
          color: pal.red
          font.weight: Font.Bold
          font.pixelSize: 20
        }
        Image {
          id: cover
          anchors.fill: parent
          source: root.player && root.player.trackArtUrl ? root.player.trackArtUrl : ""
          fillMode: Image.PreserveAspectCrop
          asynchronous: true
          sourceSize: Qt.size(160, 160)
        }
        Rectangle { anchors.fill: parent; color: "transparent"; border.color: pal.redLine; border.width: 1 }
      }

      Column {
        anchors.left: art.right
        anchors.leftMargin: 16
        anchors.right: parent.right
        anchors.rightMargin: 20
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3
        Caption { text: "NOW PLAYING  //  " + root.station; color: pal.red; font.pixelSize: 10 }
        Label {
          width: parent.width
          text: root.player ? String(root.player.trackTitle || "").toUpperCase() : ""
          font.weight: Font.Bold
          font.pixelSize: 20
        }
        Label {
          width: parent.width
          text: root.player ? String(root.player.trackArtist || "") : ""
          color: pal.textDim
          font.pixelSize: 15
        }
      }
    }
  }
}

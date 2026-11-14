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

  readonly property var players: Mpris.players ? Mpris.players.values.filter(function(p) { return p.trackTitle || p.isPlaying }) : []
  readonly property var autoPlayer: {
    var fallback = null
    for (var i = 0; i < players.length; i++) {
      var p = players[i]
      if (p.isPlaying) return p
      if (!fallback) fallback = p
    }
    return fallback
  }

  // A source picked from the right-click menu holds until another player starts
  // playing; then the radio follows whatever is actually on air again.
  property string pinned: ""
  property var onAir: []
  readonly property var pinnedPlayer: players.find(function(p) { return p.dbusName === root.pinned }) || null
  readonly property var player: pinnedPlayer || autoPlayer
  readonly property var playingNow: players.filter(function(p) { return p.isPlaying }).map(function(p) { return p.dbusName })
  onPlayingNowChanged: {
    var before = onAir
    if (pinned !== "" && playingNow.some(function(name) { return name !== root.pinned && before.indexOf(name) < 0 })) pinned = ""
    onAir = playingNow
  }
  function pin(p) {
    pinned = p ? p.dbusName : ""
    onAir = playingNow
    sourcesOpen = false
  }

  readonly property bool playing: player !== null && player.isPlaying
  function nameOf(p) { return p ? String(p.identity || p.desktopEntry || "PLAYER") : "" }
  readonly property string identity: nameOf(player)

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
      if (mouse.button === Qt.RightButton) root.toggleSources()
      else if (mouse.button === Qt.MiddleButton) { if (root.player.canGoNext) root.player.next() }
      else if (root.player.canTogglePlaying) root.player.togglePlaying()
    }
    onWheel: function(wheel) {
      if (!root.player) return
      if (wheel.angleDelta.y < 0 && root.player.canGoNext) root.player.next()
      else if (wheel.angleDelta.y > 0 && root.player.canGoPrevious) root.player.previous()
    }
    onEntered: if (root.bar && !root.sourcesOpen) root.bar.showTooltip(root, root.identity.toUpperCase() + (root.pinned !== "" ? " (PINNED)" : "") + "  //  CLICK PLAY/PAUSE  //  RIGHT SOURCES  //  MIDDLE NEXT")
    onExited: if (root.bar) root.bar.hideTooltip(root)
  }

  // Sources: every player, picked from a dropdown under the widget.
  property bool sourcesOpen: false
  property real menuX: 0
  function toggleSources() {
    if (root.bar) root.bar.hideTooltip(root)
    if (!sourcesOpen) {
      var at = root.mapToItem(null, 0, 0)
      menuX = at.x
    }
    sourcesOpen = !sourcesOpen
  }

  ShellIpc {
    target: "nightcity.radio"
    function sources(): void { root.toggleSources() }
  }

  PanelWindow {
    screen: root.QsWindow.window ? root.QsWindow.window.screen : null
    visible: root.sourcesOpen || !menu.gone
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "nightcity-panel"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.sourcesOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    onVisibleChanged: if (visible) menuKeys.forceActiveFocus()
    Item {
      id: menuKeys
      anchors.fill: parent
      focus: true
      Keys.onEscapePressed: root.sourcesOpen = false
    }
    MouseArea { anchors.fill: parent; enabled: root.sourcesOpen; onClicked: root.sourcesOpen = false }

    Surface {
      id: menu
      shown: root.sourcesOpen
      width: 400
      height: menuBody.implicitHeight + 36
      x: Math.max(10, Math.min(parent.width - width - 10, root.menuX))
      y: root.barSize + 10
      transformOrigin: Item.Top
      MouseArea { anchors.fill: parent }

      Column {
        id: menuBody
        x: 18; y: 18
        width: parent.width - 36
        spacing: 6

        Item {
          width: parent.width
          height: 26
          Label { anchors.verticalCenter: parent.verticalCenter; text: "SOURCES"; color: pal.red; font.weight: Font.Bold; font.pixelSize: 18; font.letterSpacing: 3 }
          Caption {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: root.pinned !== "" ? "PINNED" : "FOLLOWING ON AIR"
            color: root.pinned !== "" ? pal.cyan : pal.redDim
          }
        }
        Rectangle { width: parent.width; height: 1; color: pal.redLine }

        Repeater {
          model: [null].concat(root.players)
          Item {
            id: src
            required property var modelData
            required property int index
            readonly property bool isAuto: modelData === null
            readonly property bool tuned: isAuto ? root.pinned === "" : (root.pinned !== "" && modelData === root.player)
            readonly property bool live: !isAuto && modelData === root.player
            width: menuBody.width
            height: isAuto ? 44 : 58
            Chamfer {
              anchors.fill: parent
              cut: 8
              fill: src.tuned ? Qt.rgba(1, 0.38, 0.345, 0.12) : (srcMouse.containsMouse ? pal.redFaint : "transparent")
              stroke: src.tuned ? pal.cyan : (srcMouse.containsMouse ? pal.red : pal.redFaint)
            }
            Rectangle {
              x: 14
              anchors.verticalCenter: parent.verticalCenter
              width: 8; height: 8; radius: 4
              visible: !src.isAuto
              color: !src.isAuto && src.modelData.isPlaying ? pal.red : pal.redDim
            }
            Column {
              x: 32
              anchors.verticalCenter: parent.verticalCenter
              width: parent.width - 44
              spacing: 0
              Caption {
                text: src.isAuto ? "AUTO  //  FOLLOW WHAT'S PLAYING"
                  : root.stationFor(root.nameOf(src.modelData)) + "  //  " + root.nameOf(src.modelData).toUpperCase() + (src.modelData.isPlaying ? "  //  ON AIR" : "")
                color: src.tuned ? pal.cyan : (src.live ? pal.red : pal.redDim)
              }
              Label {
                visible: !src.isAuto
                width: parent.width
                text: src.isAuto ? "" : (src.modelData.trackArtist ? src.modelData.trackArtist + "  //  " : "") + (src.modelData.trackTitle || "")
                opacity: !src.isAuto && src.modelData.isPlaying ? 1 : 0.7
                font.pixelSize: 14
              }
            }
            MouseArea {
              id: srcMouse
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: root.pin(src.modelData)
            }
          }
        }
        Caption {
          visible: root.players.length < 2
          text: "ONLY ONE SOURCE ON AIR"
          color: pal.redDim
        }
      }
    }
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

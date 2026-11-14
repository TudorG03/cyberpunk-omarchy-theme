import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Commons as Commons
import "../nightcity-kit"

// An incoming holocall in the top-left corner. Payload (all optional):
//   {"name": "...", "message": "...", "portrait": "/path.png", "seconds": 9}
Item {
  id: root

  property var shell: null
  property var manifest: null

  Pal { id: pal }

  readonly property string themeDir: Quickshell.env("HOME") + "/.config/omarchy/themes/night-city/holocall"
  readonly property var lines: [
    "Wake up, samurai. We've got a city to burn.",
    "Nice rig. Shame about the corpo firmware. Let's fix that.",
    "Night City never sleeps. Neither do your daemons, apparently.",
    "Jacked in again? Try not to flatline this time.",
    "Every system has a back door. This one's yours.",
    "Clock's ticking, choom. Gigs don't run themselves."
  ]

  property bool opened: false
  property real enter: 0
  property string caller: "JOHNNY SILVERHAND"
  property string message: ""
  property string portrait: ""
  property int typed: 0
  property bool jitter: false
  property var targetScreen: null

  function open(payloadJson) {
    var p = {}
    try { p = JSON.parse(payloadJson || "{}") } catch (e) { p = {} }
    caller = String(p.name || "JOHNNY SILVERHAND").toUpperCase()
    message = String(p.message || lines[Math.floor(Math.random() * lines.length)])
    portrait = p.portrait !== undefined ? String(p.portrait) : "file://" + themeDir + "/johnny.png"
    var monitor = Hyprland.focusedMonitor
    targetScreen = Quickshell.screens.find(function(s) { return monitor && s.name === monitor.name }) || Quickshell.screens[0]
    typed = 0
    opened = true
    enter = 0
    enterAnim.restart()
    typer.restart()
    life.interval = Math.max(3, Number(p.seconds || 9)) * 1000
    life.restart()
    if (p.silent !== true)
      Quickshell.execDetached(["sh", "-c", "[ -e \"$1\" ] || exec pw-play --volume=0.35 \"$2\"", "_",
        Quickshell.env("HOME") + "/.local/state/omarchy/night-city-sfx-off", themeDir + "/ring.wav"])
  }

  function close() {
    life.stop()
    exitAnim.restart()
  }

  function dismiss() {
    if (shell && typeof shell.hide === "function") shell.hide("nightcity.holocall")
    else close()
  }

  NumberAnimation { id: enterAnim; target: root; property: "enter"; to: 1; duration: Commons.Style.duration(220); easing.type: Easing.OutCubic }
  NumberAnimation { id: exitAnim; target: root; property: "enter"; to: 0; duration: Commons.Style.duration(140); onFinished: root.opened = false }
  Timer { id: life; onTriggered: root.dismiss() }
  Timer {
    id: typer
    interval: 28
    repeat: true
    onTriggered: { root.typed++; if (root.typed >= root.message.length) stop() }
  }
  // Signal noise: a brief horizontal jump every so often.
  Timer {
    interval: 900
    running: root.opened
    repeat: true
    onTriggered: { root.jitter = Math.random() < 0.35; jitterEnd.restart() }
  }
  Timer { id: jitterEnd; interval: 90; onTriggered: root.jitter = false }

  PanelWindow {
    visible: root.opened
    screen: root.targetScreen
    anchors { top: true; left: true }
    margins { top: 44; left: 12 }
    implicitWidth: 660
    implicitHeight: 230
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "nightcity-holocall"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Surface {
      anchors.fill: parent
      anchors.margins: 16
      shown: true
      opacity: root.enter
      notchRight: true
      accent: pal.cyan
      border: Qt.rgba(0.37, 0.96, 1, 0.5)
      transform: Translate { x: (1 - root.enter) * -24 + (root.jitter ? 4 : 0) }

      // Header.
      Row {
        x: 22; y: 12
        spacing: 10
        Rectangle {
          width: 10; height: 10
          anchors.verticalCenter: parent.verticalCenter
          color: pal.yellow
          SequentialAnimation on opacity {
            running: root.opened
            loops: Animation.Infinite
            NumberAnimation { to: 0.2; duration: 380 }
            NumberAnimation { to: 1; duration: 380 }
          }
        }
        Caption { text: "INCOMING HOLOCALL"; color: pal.yellow; font.pixelSize: 13; font.letterSpacing: 3 }
        Caption { text: "//  ENCRYPTED  //  CH 07"; color: pal.cyanDim; font.pixelSize: 13 }
      }

      // Portrait.
      Item {
        id: face
        x: 22; y: 42
        width: 124; height: 124
        Rectangle { anchors.fill: parent; color: "#06171b" }
        Image {
          id: portraitImg
          anchors.fill: parent
          anchors.margins: 2
          source: root.portrait
          fillMode: Image.PreserveAspectCrop
          asynchronous: true
          opacity: 0.92
        }
        Text {
          visible: portraitImg.status !== Image.Ready
          anchors.centerIn: parent
          textFormat: Text.PlainText
          renderType: Text.NativeRendering
          text: root.caller.charAt(0)
          color: pal.cyan
          font.family: pal.display; font.weight: Font.Bold; font.pixelSize: 64
        }
        // Holo tint and scanlines.
        Rectangle { anchors.fill: parent; color: Qt.rgba(0.2, 0.9, 1, 0.16) }
        Column {
          anchors.fill: parent
          clip: true
          Repeater {
            model: 42
            Rectangle { width: face.width; height: 3; color: "transparent"
              Rectangle { width: parent.width; height: 1; color: Qt.rgba(0, 0, 0, 0.35) } }
          }
        }
        Rectangle { anchors.fill: parent; color: "transparent"; border.color: pal.cyan; border.width: 1 }
        Rectangle { x: -4; y: -4; width: 14; height: 2; color: pal.cyan }
        Rectangle { x: -4; y: -4; width: 2; height: 14; color: pal.cyan }
        Rectangle { x: face.width - 10; y: face.height + 2; width: 14; height: 2; color: pal.cyan }
        Rectangle { x: face.width + 2; y: face.height - 10; width: 2; height: 14; color: pal.cyan }
      }

      Column {
        anchors.left: face.right
        anchors.leftMargin: 20
        anchors.right: parent.right
        anchors.rightMargin: 24
        y: 44
        spacing: 4
        Text {
          width: parent.width
          textFormat: Text.PlainText
          renderType: Text.NativeRendering
          text: root.caller
          color: pal.cyan
          elide: Text.ElideRight
          font.family: pal.display; font.weight: Font.Bold; font.pixelSize: 30; font.letterSpacing: 1
        }
        Rectangle { width: parent.width; height: 1; color: pal.cyan; opacity: 0.35 }
        Text {
          width: parent.width
          textFormat: Text.PlainText
          renderType: Text.NativeRendering
          text: root.message.substring(0, root.typed) + (root.typed < root.message.length ? "▌" : "")
          color: pal.text
          wrapMode: Text.Wrap
          maximumLineCount: 3
          font.family: pal.display; font.weight: Font.Medium; font.pixelSize: 19
        }
      }

      Caption {
        anchors.right: parent.right
        anchors.rightMargin: 26
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 10
        text: "CLICK TO END CALL"
        color: pal.cyanDim
      }

      MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.dismiss() }
    }
  }
}

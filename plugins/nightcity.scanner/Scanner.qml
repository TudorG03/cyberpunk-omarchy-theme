import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons as Commons
import "../nightcity-kit"

// Optics scan. A beam sweeps down the screen; each window it passes gets
// corner brackets and an intel card read from /proc.
Item {
  id: root

  property var shell: null
  property var manifest: null

  Pal { id: pal }

  property bool opened: false
  property real beam: 0          // 0..1 sweep position
  property real fade: 0
  property var targets: []
  property var procs: ({})
  property var sys: ({ host: "", kernel: "", uptime: 0, ip: "" })
  property var targetScreen: null
  property string focusedAddress: ""

  readonly property real sx: targetScreen ? targetScreen.x : 0
  readonly property real sy: targetScreen ? targetScreen.y : 0

  function open(payloadJson) {
    var monitor = Hyprland.focusedMonitor
    targetScreen = Quickshell.screens.find(function(screen) { return monitor && screen.name === monitor.name }) || Quickshell.screens[0]
    var active = Hyprland.activeToplevel
    focusedAddress = active ? String(active.address || "") : ""
    targets = []
    beam = 0
    reader.running = true
  }

  function close() {
    sweep.stop()
    fadeOut.start()
  }

  function dismiss(action) {
    pendingAction = action || null
    if (shell && typeof shell.hide === "function") shell.hide("nightcity.scanner")
    else close()
  }

  property var pendingAction: null

  function parse(text) {
    var lines = String(text || "").split("\n")
    var list = []
    var procs = {}
    try { list = JSON.parse(lines[0] || "[]") } catch (e) { list = [] }
    for (var i = 1; i < lines.length; i++) {
      var f = lines[i].trim().split(/\s+/)
      if (f[0] === "proc") procs[f[1]] = { rss: Number(f[2]), threads: Number(f[3]), age: Number(f[4]), comm: f.slice(5).join(" ") }
      else if (f[0] === "sys") root.sys = { host: f[1] || "", kernel: f[2] || "", uptime: Number(f[3] || 0), ip: f[4] || "" }
    }
    root.procs = procs
    root.targets = list
    root.opened = true
    fade = 1
    sweep.restart()
    var home = Quickshell.env("HOME")
    Quickshell.execDetached(["sh", "-c", "[ -e \"$1\" ] || exec pw-play --volume=0.4 \"$2\"", "_",
      home + "/.local/state/omarchy/night-city-sfx-off", home + "/.config/omarchy/themes/night-city/sfx/scan.wav"])
  }

  function duration(s) {
    s = Math.max(0, Math.floor(s))
    var d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60)
    if (d > 0) return d + "D " + h + "H"
    if (h > 0) return h + "H " + m + "M"
    return m + "M " + (s % 60) + "S"
  }

  function threat(p) {
    if (!p) return { label: "UNKNOWN", color: pal.textDim }
    var mb = p.rss / 1024
    if (mb > 2048) return { label: "HIGH", color: pal.hot }
    if (mb > 600) return { label: "MODERATE", color: pal.yellow }
    return { label: "LOW", color: pal.green }
  }

  Process {
    id: reader
    command: [Qt.resolvedUrl("scan.sh").toString().replace("file://", "")]
    stdout: StdioCollector { onStreamFinished: root.parse(text) }
  }

  NumberAnimation {
    id: sweep
    target: root
    property: "beam"
    from: 0
    to: 1.15
    duration: Commons.Style.duration(900)
    easing.type: Easing.InOutQuad
  }

  NumberAnimation {
    id: fadeOut
    target: root
    property: "fade"
    to: 0
    duration: Commons.Style.duration(140)
    onFinished: {
      root.opened = false
      var action = root.pendingAction
      root.pendingAction = null
      if (action) {
        actionDelay.action = action
        actionDelay.restart()
      }
    }
  }

  Timer {
    id: actionDelay
    property var action: null
    interval: 80
    onTriggered: if (action) action()
  }

  PanelWindow {
    id: panel
    visible: root.opened
    screen: root.targetScreen
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "nightcity-scanner"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    Item {
      anchors.fill: parent
      opacity: root.fade
      focus: true
      Keys.onPressed: function(event) { root.dismiss(); event.accepted = true }

      // Red wash and scanlines over everything.
      Rectangle { anchors.fill: parent; color: Qt.rgba(0.18, 0.02, 0.05, 0.38) }
      Column {
        anchors.fill: parent
        Repeater {
          model: Math.ceil(panel.height / 4)
          Rectangle { width: panel.width; height: 4; color: "transparent"
            Rectangle { width: parent.width; height: 1; color: Qt.rgba(0, 0, 0, 0.22) } }
        }
      }

      MouseArea { anchors.fill: parent; onClicked: root.dismiss() }

      // Targets.
      Repeater {
        model: root.targets
        Item {
          id: target
          required property var modelData
          readonly property var p: root.procs[String(modelData.pid)]
          readonly property var t: root.threat(p)
          readonly property bool focused: String(modelData.address).replace(/^0x/, "") === root.focusedAddress.replace(/^0x/, "")
          readonly property color tone: focused ? pal.cyan : pal.red
          readonly property bool revealed: root.beam * panel.height > y + Math.min(height * 0.35, 260) + x * 0.05
          x: modelData.at[0] - root.sx
          y: modelData.at[1] - root.sy
          width: modelData.size[0]
          height: modelData.size[1]
          opacity: revealed ? 1 : 0
          Behavior on opacity { NumberAnimation { duration: Commons.Style.duration(120) } }

          Rectangle { anchors.fill: parent; color: Qt.rgba(target.tone.r, target.tone.g, target.tone.b, 0.06) }

          // Corner brackets.
          Repeater {
            model: 4
            Item {
              required property int index
              readonly property bool isRight: index % 2 === 1
              readonly property bool isBottom: index >= 2
              x: isRight ? target.width - 36 : 0
              y: isBottom ? target.height - 36 : 0
              width: 36; height: 36
              Rectangle { x: parent.isRight ? 33 : 0; width: 3; height: 36; color: target.tone }
              Rectangle { y: parent.isBottom ? 33 : 0; width: 36; height: 3; color: target.tone }
            }
          }

          // Intel card.
          Item {
            id: card
            x: 18
            y: 18
            width: 300
            height: info.implicitHeight + 28
            Surface {
              anchors.fill: parent
              cut: 12
              notchRight: true
              accent: target.tone
              border: Qt.rgba(target.tone.r, target.tone.g, target.tone.b, 0.55)
            }
            Column {
              id: info
              x: 16; y: 12
              width: parent.width - 32
              spacing: 2
              Text {
                textFormat: Text.PlainText
                renderType: Text.NativeRendering
                text: String(target.modelData.class || "UNKNOWN").split(".").pop().toUpperCase()
                color: target.tone
                font.family: pal.display; font.weight: Font.Bold; font.pixelSize: 26
                width: parent.width; elide: Text.ElideRight
              }
              Caption { text: "PID " + target.modelData.pid + "  //  " + (target.p ? target.p.comm : "?"); color: pal.textDim }
              Rectangle { width: parent.width; height: 1; color: target.tone; opacity: 0.35 }
              Repeater {
                model: [
                  ["MEMORY", target.p ? (target.p.rss / 1024).toFixed(0) + " MB" : "--"],
                  ["THREADS", target.p ? String(target.p.threads) : "--"],
                  ["RUNNING", target.p ? root.duration(target.p.age) : "--"],
                  ["SIZE", target.modelData.size[0] + "x" + target.modelData.size[1]]
                ]
                Item {
                  required property var modelData
                  width: info.width; height: 18
                  Caption { text: modelData[0]; color: pal.red }
                  Caption { anchors.right: parent.right; text: modelData[1]; color: pal.text; font.letterSpacing: 0.8 }
                }
              }
              Item {
                width: info.width; height: 26
                Caption { anchors.verticalCenter: parent.verticalCenter; text: "THREAT LEVEL"; color: pal.red }
                Rectangle {
                  anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                  width: threatText.implicitWidth + 16; height: 20
                  color: target.t.color
                  Text { id: threatText; anchors.centerIn: parent; textFormat: Text.PlainText; text: target.t.label; color: pal.ink
                    font.family: pal.display; font.weight: Font.Bold; font.pixelSize: 14 }
                }
              }
            }
          }

          MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
              var address = target.modelData.address
              root.dismiss(function() { Hyprland.dispatch("hl.dsp.focus({ window = \"address:" + address + "\" })") })
            }
          }
        }
      }

      // The beam.
      Item {
        y: root.beam * panel.height - 120
        width: panel.width
        height: 122
        visible: root.beam < 1.1
        Rectangle {
          anchors.fill: parent
          gradient: Gradient {
            GradientStop { position: 0; color: "transparent" }
            GradientStop { position: 1; color: Qt.rgba(0.37, 0.96, 1, 0.22) }
          }
        }
        Rectangle { y: 120; width: parent.width; height: 2; color: pal.cyan }
      }

      // Header.
      Column {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 40
        spacing: 2
        Text {
          anchors.horizontalCenter: parent.horizontalCenter
          textFormat: Text.PlainText
          renderType: Text.NativeRendering
          text: root.beam < 1 ? "SCANNING" + ".".repeat(1 + Math.floor(root.beam * 9) % 3) : "SCAN COMPLETE"
          color: root.beam < 1 ? pal.cyan : pal.yellow
          font.family: pal.display; font.weight: Font.Bold; font.pixelSize: 34; font.letterSpacing: 6
        }
        Caption {
          anchors.horizontalCenter: parent.horizontalCenter
          text: root.targets.length + " TARGET" + (root.targets.length === 1 ? "" : "S") + " ACQUIRED  //  CLICK A TARGET TO FOCUS  //  ANY KEY TO EXIT"
          color: pal.red; font.pixelSize: 12
        }
      }

      // Footer readout.
      Column {
        x: 40
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 36
        spacing: 2
        Caption { text: "OPTICS // NET.OS 2077"; color: pal.yellow; font.pixelSize: 12 }
        Caption { text: "HOST  " + root.sys.host.toUpperCase(); color: pal.red; font.pixelSize: 12 }
        Caption { text: "KERNEL  " + root.sys.kernel; color: pal.red; font.pixelSize: 12 }
        Caption { text: "UPTIME  " + root.duration(root.sys.uptime); color: pal.red; font.pixelSize: 12 }
        Caption { text: "NET ID  " + root.sys.ip; color: pal.cyan; font.pixelSize: 12 }
      }
    }
  }
}

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import "../nightcity-kit"

// Cyberware diagnostics, dropped under the bar's right end: per-thread CPU,
// memory, GPU, storage, network and the busiest processes.
PanelWindow {
  id: panel
  property bool open: false
  property int barSize: 34
  signal dismissed()

  Pal { id: pal }

  visible: open || !card.gone
  anchors { top: true; bottom: true; left: true; right: true }
  color: "transparent"
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.namespace: "nightcity-panel"
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

  property var cores: []
  property var lastCores: ({})
  property real memTotal: 0
  property real memUsed: 0
  property real diskUsed: 0
  property real diskSize: 1
  property real rxRate: 0
  property real txRate: 0
  property var lastNet: null
  property var gpu: null
  property int temp: -1
  property int uptime: 0
  property var procs: []

  function gb(bytes) { return (bytes / 1073741824).toFixed(1) }
  function rate(bps) {
    if (bps > 1048576) return (bps / 1048576).toFixed(1) + " MB/S"
    return (bps / 1024).toFixed(0) + " KB/S"
  }
  function duration(s) {
    var d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60)
    return (d > 0 ? d + "D " : "") + h + "H " + m + "M"
  }

  function parse(text) {
    var now = Date.now()
    var cores = []
    var procs = []
    var lines = String(text || "").split("\n")
    for (var i = 0; i < lines.length; i++) {
      var f = lines[i].trim().split(/\s+/)
      if (f[0] === "core") {
        var busy = Number(f[2]), idle = Number(f[3]), prev = lastCores[f[1]]
        var load = prev && (busy - prev.busy + idle - prev.idle) > 0 ? (busy - prev.busy) / (busy - prev.busy + idle - prev.idle) : 0
        lastCores[f[1]] = { busy: busy, idle: idle }
        cores.push(load)
      } else if (f[0] === "mem") {
        memTotal = Number(f[1]) * 1024
        memUsed = (Number(f[1]) - Number(f[2])) * 1024
      } else if (f[0] === "disk") {
        diskUsed = Number(f[1]); diskSize = Math.max(1, Number(f[2]))
      } else if (f[0] === "net") {
        var rx = Number(f[1]), tx = Number(f[2])
        if (lastNet) {
          var dt = Math.max(0.1, (now - lastNet.at) / 1000)
          rxRate = Math.max(0, (rx - lastNet.rx) / dt)
          txRate = Math.max(0, (tx - lastNet.tx) / dt)
        }
        lastNet = { rx: rx, tx: tx, at: now }
      } else if (f[0] === "gpu") {
        gpu = { util: Number(f[1]), used: Number(f[2]), total: Math.max(1, Number(f[3])), temp: Number(f[4]), name: f.slice(5).join(" ") }
      } else if (f[0] === "temp") {
        temp = Number(f[1])
      } else if (f[0] === "up") {
        uptime = Number(f[1])
      } else if (f[0] === "proc") {
        procs.push({ cpu: Number(f[1]), mem: Number(f[2]), name: f.slice(3).join(" ") })
      }
    }
    panel.cores = cores
    panel.procs = procs
  }

  Process {
    id: reader
    command: [Qt.resolvedUrl("diag.sh").toString().replace("file://", "")]
    stdout: StdioCollector { onStreamFinished: panel.parse(text) }
  }
  Timer { interval: 1500; running: panel.open; repeat: true; triggeredOnStart: true; onTriggered: if (!reader.running) reader.running = true }

  onVisibleChanged: if (visible) keys.forceActiveFocus()
  Item { id: keys; anchors.fill: parent; focus: true; Keys.onEscapePressed: panel.dismissed() }
  MouseArea { anchors.fill: parent; enabled: panel.open; onClicked: panel.dismissed() }

  component Section: Item {
    property string title: ""
    property string value: ""
    property color tone: pal.text
    width: parent ? parent.width : 0
    height: 20
    Caption { text: parent.title; color: pal.red; font.pixelSize: 11 }
    Caption { anchors.right: parent.right; text: parent.value; color: parent.tone; font.pixelSize: 11; font.letterSpacing: 1 }
  }

  component Bar: Item {
    property real value: 0
    width: parent ? parent.width : 0
    height: 6
    Rectangle { anchors.fill: parent; color: pal.redDeep }
    Rectangle {
      width: parent.width * Math.max(0, Math.min(1, parent.value))
      height: parent.height
      color: parent.value >= 0.9 ? pal.hot : (parent.value >= 0.7 ? pal.yellow : pal.red)
      Behavior on width { NumberAnimation { duration: Style.duration(300) } }
    }
  }

  Surface {
    id: card
    shown: panel.open
    width: 560
    height: body.implicitHeight + 44
    x: parent.width - width - 16
    y: panel.barSize + 10
    transformOrigin: Item.TopRight
    MouseArea { anchors.fill: parent }

    Column {
      id: body
      x: 24; y: 20
      width: parent.width - 48
      spacing: 10

      Item {
        width: parent.width
        height: 34
        Label {
          text: "CYBERWARE DIAGNOSTICS"
          color: pal.red
          font.weight: Font.Bold; font.pixelSize: 24; font.letterSpacing: 2
        }
        Caption { anchors.right: parent.right; anchors.bottom: parent.bottom; text: "UPTIME " + panel.duration(panel.uptime); color: pal.textDim }
      }
      Rectangle { width: parent.width; height: 1; color: pal.redLine }

      Section {
        title: "CYBERDECK // " + panel.cores.length + " THREADS"
        value: (panel.temp >= 0 ? panel.temp + "°C  " : "") + Math.round(panel.cores.reduce(function(a, b) { return a + b }, 0) / Math.max(1, panel.cores.length) * 100) + "%"
      }
      Row {
        spacing: 4
        Repeater {
          model: panel.cores
          Item {
            required property real modelData
            width: (body.width - (panel.cores.length - 1) * 4) / Math.max(1, panel.cores.length)
            height: 46
            Rectangle { anchors.fill: parent; color: pal.redDeep }
            Rectangle {
              anchors.bottom: parent.bottom
              width: parent.width
              height: parent.height * Math.max(0.02, modelData)
              color: modelData >= 0.9 ? pal.hot : (modelData >= 0.6 ? pal.yellow : pal.red)
              Behavior on height { NumberAnimation { duration: Style.duration(300) } }
            }
          }
        }
      }

      Section { title: "NEURAL RAM"; value: panel.gb(panel.memUsed) + " / " + panel.gb(panel.memTotal) + " GB" }
      Bar { value: panel.memUsed / Math.max(1, panel.memTotal) }

      Section {
        visible: panel.gpu !== null
        title: "OPTICS CORE // " + (panel.gpu ? panel.gpu.name.toUpperCase() : "")
        value: panel.gpu ? panel.gpu.util + "%  " + panel.gpu.temp + "°C" : ""
      }
      Bar { visible: panel.gpu !== null; value: panel.gpu ? panel.gpu.util / 100 : 0 }
      Section {
        visible: panel.gpu !== null
        title: "VRAM"
        value: panel.gpu ? (panel.gpu.used / 1024).toFixed(1) + " / " + (panel.gpu.total / 1024).toFixed(1) + " GB" : ""
      }
      Bar { visible: panel.gpu !== null; value: panel.gpu ? panel.gpu.used / panel.gpu.total : 0 }

      Section { title: "SHARD STORAGE // ROOT"; value: panel.gb(panel.diskUsed) + " / " + panel.gb(panel.diskSize) + " GB" }
      Bar { value: panel.diskUsed / panel.diskSize }

      Section { title: "NET UPLINK"; value: "▼ " + panel.rate(panel.rxRate) + "   ▲ " + panel.rate(panel.txRate) }

      Rectangle { width: parent.width; height: 1; color: pal.redLine }
      Section { title: "ACTIVE DAEMONS"; value: "CPU  //  MEM"; tone: pal.redDim }
      Repeater {
        model: panel.procs
        Item {
          required property var modelData
          required property int index
          width: body.width
          height: 22
          Rectangle { width: 2; height: 14; y: 4; color: index === 0 ? pal.cyan : pal.redLine }
          Label {
            x: 12
            text: String(modelData.name).toUpperCase()
            font.pixelSize: 15
          }
          Caption {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: modelData.cpu.toFixed(1) + "%  //  " + modelData.mem.toFixed(1) + "%"
            color: pal.textDim
            font.pixelSize: 11
          }
        }
      }
      Caption { text: "ESC TO CLOSE  //  RIGHT-CLICK THE METERS FOR BTOP"; font.pixelSize: 10 }
    }
  }
}

import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Ui
import "../nightcity-kit"

BarWidget {
  id: root
  moduleName: "nightcity.cyberware"

  Pal { id: pal }

  property real cpu: 0
  property real mem: 0
  property real memUsedGb: 0
  property int temp: -1
  property int gpu: -1
  property var last: null

  implicitWidth: meters.implicitWidth + 24
  implicitHeight: barSize

  function parse(text) {
    var lines = String(text || "").split("\n")
    for (var i = 0; i < lines.length; i++) {
      var f = lines[i].trim().split(/\s+/)
      if (f[0] === "cpu" && f.length >= 3) {
        var busy = Number(f[1]), idle = Number(f[2])
        if (root.last) {
          var db = busy - root.last.busy, di = idle - root.last.idle
          if (db + di > 0) root.cpu = db / (db + di)
        }
        root.last = { busy: busy, idle: idle }
      } else if (f[0] === "mem" && f.length >= 3) {
        var total = Number(f[1]), avail = Number(f[2])
        if (total > 0) {
          root.mem = (total - avail) / total
          root.memUsedGb = (total - avail) / 1048576
        }
      } else if (f[0] === "temp") {
        root.temp = Number(f[1])
      } else if (f[0] === "gpu" && f[1] !== undefined && f[1] !== "") {
        root.gpu = Number(f[1])
      }
    }
  }

  Process {
    id: sampler
    command: [Qt.resolvedUrl("sample.sh").toString().replace("file://", "")]
    stdout: StdioCollector { onStreamFinished: root.parse(text) }
  }
  Timer {
    interval: 2000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: if (!sampler.running) sampler.running = true
  }

  Row {
    id: meters
    x: 12
    anchors.verticalCenter: parent.verticalCenter
    spacing: 14

    Meter { label: "CPU"; value: root.cpu; readout: Math.round(root.cpu * 100) + "%" }
    Meter { label: "RAM"; value: root.mem; readout: root.memUsedGb.toFixed(1) + "G" }
    Meter { visible: root.gpu >= 0; label: "GPU"; value: root.gpu / 100; readout: root.gpu + "%" }
    Meter { visible: root.temp >= 0; label: "TEMP"; value: Math.max(0, (root.temp - 30) / 65); readout: root.temp + "°" }
  }

  MouseArea {
    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    cursorShape: Qt.PointingHandCursor
    onClicked: function(mouse) {
      if (root.bar) root.bar.hideTooltip(root)
      if (mouse.button === Qt.RightButton) { if (root.bar) root.bar.run("omarchy-launch-or-focus-tui btop") }
      else root.diagOpen = !root.diagOpen
    }
    onEntered: if (root.bar && !root.diagOpen) root.bar.showTooltip(root, "CLICK FOR DIAGNOSTICS  //  RIGHT-CLICK FOR BTOP")
    onExited: if (root.bar) root.bar.hideTooltip(root)
  }

  property bool diagOpen: false
  ShellIpc {
    target: "nightcity.cyberware"
    function diagnostics(): void { root.diagOpen = !root.diagOpen }
  }
  DiagPanel {
    screen: root.QsWindow.window ? root.QsWindow.window.screen : null
    open: root.diagOpen
    barSize: root.barSize
    onDismissed: root.diagOpen = false
  }
}

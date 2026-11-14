import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import "../nightcity-kit"

// Omarchy reminders as the game's quest tracker: top right, click-through,
// shown only while a reminder is running. Set one with `omarchy reminder 25 "Deliver the shard"`.
Item {
  id: root
  property var shell: null

  Pal { id: pal }

  property var gigs: []
  property real fetchedAt: 0
  property real now: Date.now()

  function load(text) {
    try {
      var data = JSON.parse(text || "{}")
      gigs = (data.reminders || []).slice(0, 4)
      fetchedAt = Date.now()
    } catch (e) {
      gigs = []
    }
  }

  function timeLeft(gig) {
    var s = Math.max(0, Math.round(gig.remainingSeconds - (now - fetchedAt) / 1000))
    var h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60), sec = s % 60
    return (h > 0 ? h + ":" + (m < 10 ? "0" : "") : "") + m + ":" + (sec < 10 ? "0" : "") + sec
  }

  Process {
    id: reader
    command: ["omarchy-reminder", "show", "--json"]
    stdout: StdioCollector { onStreamFinished: root.load(text) }
  }
  Timer { interval: 15000; running: true; repeat: true; triggeredOnStart: true; onTriggered: if (!reader.running) reader.running = true }
  Timer { interval: 1000; running: root.gigs.length > 0; repeat: true; onTriggered: root.now = Date.now() }

  Variants {
    model: Quickshell.screens
    PanelWindow {
      required property var modelData
      screen: modelData
      visible: root.gigs.length > 0
      anchors { top: true; right: true }
      margins { top: Style.bar.sizeHorizontal + 110; right: 24 }
      implicitWidth: 320
      implicitHeight: list.implicitHeight + 8
      color: "transparent"
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.namespace: "nightcity-gigs"
      WlrLayershell.layer: WlrLayer.Top
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      mask: Region {}

      Column {
        id: list
        width: parent.width
        spacing: 10

        Row {
          spacing: 8
          Rectangle { width: 9; height: 9; rotation: 45; antialiasing: true; color: pal.yellow; anchors.verticalCenter: parent.verticalCenter }
          Caption { text: "ACTIVE GIGS"; color: pal.yellow; font.pixelSize: 13; font.letterSpacing: 3 }
        }

        Repeater {
          model: root.gigs
          Item {
            required property var modelData
            required property int index
            width: list.width
            height: 46
            Rectangle { x: 0; y: 4; width: 3; height: 38; color: index === 0 ? pal.yellow : pal.red }
            Text {
              x: 14; y: 0
              width: parent.width - 14
              textFormat: Text.PlainText
              renderType: Text.NativeRendering
              text: String(modelData.label || "").toUpperCase()
              color: pal.text
              style: Text.Outline
              styleColor: Qt.rgba(0, 0, 0, 0.6)
              elide: Text.ElideRight
              font.family: pal.display; font.weight: Font.Bold; font.pixelSize: 18
            }
            Caption {
              x: 14; y: 26
              text: "◆ TIME LEFT  " + root.timeLeft(modelData) + "   //   DUE " + modelData.atTime
              color: index === 0 ? pal.yellow : pal.red
              style: Text.Outline
              styleColor: Qt.rgba(0, 0, 0, 0.6)
              font.pixelSize: 12
            }
          }
        }
      }
    }
  }
}

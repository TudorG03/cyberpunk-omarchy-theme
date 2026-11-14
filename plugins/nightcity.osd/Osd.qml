import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import "OsdModel.js" as OsdModel
import "../nightcity-kit"

// Volume, brightness and status as a HUD readout under the bar's right end:
// a chamfered panel, a channel label, a 20-segment meter and the value.
Item {
  id: root

  Pal { id: pal }

  property bool opened: false
  property string icon: ""
  property string message: ""
  property string iconKey: ""
  property int value: 0
  property int maxValue: 100
  property bool hasProgress: true
  property int duration: 1200

  readonly property bool muted: iconKey === "volume-muted" || iconKey === "volume-mute" || iconKey === "muted" || iconKey === "mute"
  readonly property real fraction: muted ? 0 : Math.max(0, Math.min(1, value / maxValue))
  readonly property string channel: {
    if (muted) return "AUDIO // MUTED"
    if (iconKey.indexOf("volume") === 0) return "AUDIO OUTPUT"
    if (iconKey.indexOf("microphone") === 0 || iconKey.indexOf("mic") === 0) return "MIC INPUT"
    if (iconKey === "brightness" || iconKey === "display") return "OPTICS BRIGHTNESS"
    if (iconKey === "keyboard") return "KEYBOARD LIGHT"
    if (iconKey.indexOf("media") === 0 || iconKey.indexOf("player") === 0) return "RADIO"
    return "SYSTEM"
  }

  function show(iconName, rawMessage, rawValue, rawMax, rawProgressText, rawDuration) {
    var next = OsdModel.stateForShow(iconName, rawMessage, rawValue, rawMax, rawProgressText, rawDuration)
    iconKey = next.iconKey
    maxValue = next.maxValue
    hasProgress = next.hasProgress
    value = next.value
    message = next.message
    icon = next.icon
    duration = next.duration
    opened = true
    if (duration > 0) hideTimer.restart()
    else hideTimer.stop()
  }

  function open(payloadJson) {
    try {
      var p = JSON.parse(payloadJson || "{}")
      show(p.icon || "", p.message || "", p.value === undefined ? "" : String(p.value), p.max === undefined ? "100" : String(p.max), p.progressText || "", p.duration === undefined ? "1200" : String(p.duration))
    } catch (e) {}
  }

  function close() { opened = false }

  Timer { id: hideTimer; interval: root.duration; onTriggered: root.opened = false }

  IpcHandler {
    target: "osd"
    function show(payloadJson: string): string { root.open(payloadJson); return "ok" }
    function close(): string { root.close(); return "ok" }
    function state(): string { return root.opened ? "open" : "closed" }
    function ping(): string { return "ok" }
  }

  PanelWindow {
    visible: root.opened || !card.gone
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    WlrLayershell.namespace: "omarchy-osd"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    mask: Region {}

    Surface {
      id: card
      shown: root.opened
      x: parent.width - width - 16
      y: Style.bar.sizeHorizontal + 12
      width: root.hasProgress ? 360 : Math.min(520, messageRow.implicitWidth + 44)
      height: root.hasProgress ? 80 : 52
      cut: 12
      accent: root.muted ? pal.hot : pal.red
      transformOrigin: Item.TopRight

      // Progress readout.
      Item {
        visible: root.hasProgress
        anchors.fill: parent
        anchors.margins: 14

        Caption { text: root.channel; color: root.muted ? pal.hot : pal.red }
        Label {
          anchors.right: parent.right
          anchors.rightMargin: 8
          y: -7
          text: root.muted ? "--" : Math.round(root.fraction * 100)
          color: pal.text
          font.weight: Font.Bold
          font.pixelSize: 28
        }
        Row {
          id: meter
          anchors.bottom: parent.bottom
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.rightMargin: 6
          spacing: 3
          Repeater {
            model: 20
            Rectangle {
              required property int index
              readonly property bool lit: root.fraction * 20 > index + 0.01
              width: (meter.width - 19 * 3) / 20
              height: 9
              color: lit ? (index >= 18 ? pal.yellow : pal.red) : pal.redDeep
              Behavior on color { ColorAnimation { duration: Style.duration(90) } }
              transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -0.35, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
            }
          }
        }
      }

      // Message readout.
      Row {
        id: messageRow
        visible: !root.hasProgress
        x: 18
        anchors.verticalCenter: parent.verticalCenter
        spacing: 12
        Text {
          anchors.verticalCenter: parent.verticalCenter
          textFormat: Text.PlainText
          renderType: Text.NativeRendering
          text: root.icon
          color: pal.red
          font.family: "monospace"
          font.pixelSize: 18
        }
        Label {
          visible: root.message !== ""
          width: Math.min(implicitWidth, 440)
          anchors.verticalCenter: parent.verticalCenter
          text: root.message.toUpperCase()
          font.pixelSize: 16
          font.letterSpacing: 0.6
        }
      }
    }
  }
}

import QtQuick
import qs.Commons
import "../nightcity-kit"

// Label, value and ten slanted segments: the HUD's health-bar look.
// Colour only appears when something needs attention.
Item {
  id: m
  property string label: ""
  property real value: 0        // 0..1
  property string readout: ""
  readonly property bool alarmed: value >= 0.9

  Pal { id: pal }

  readonly property color tone: value >= 0.9 ? pal.hot : (value >= 0.7 ? pal.yellow : pal.red)

  implicitWidth: 96
  implicitHeight: 22

  Caption { y: 0; text: m.label; font.pixelSize: 10 }
  Caption {
    anchors.right: parent.right
    y: 0
    text: m.readout
    color: m.value >= 0.7 ? m.tone : pal.textDim
    font.pixelSize: 10
    font.letterSpacing: 0.8
  }

  Row {
    y: 15
    spacing: 2
    Repeater {
      model: 10
      Rectangle {
        required property int index
        readonly property bool lit: m.value * 10 > index + 0.15
        width: 7.8
        height: 5
        color: lit ? m.tone : pal.redDeep
        opacity: lit && m.alarmed ? blink.level : 1
        Behavior on color { ColorAnimation { duration: Style.duration(200) } }
        transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -0.4, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
      }
    }
  }

  QtObject {
    id: blink
    property real level: 1
    SequentialAnimation on level {
      running: m.alarmed
      loops: Animation.Infinite
      NumberAnimation { to: 0.35; duration: 420; easing.type: Easing.InOutSine }
      NumberAnimation { to: 1; duration: 420; easing.type: Easing.InOutSine }
    }
  }
}

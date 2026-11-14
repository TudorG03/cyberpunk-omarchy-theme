import QtQuick
import QtQuick.Effects
import qs.Commons

// The one panel every Night City popup sits on: a soft shadow, a chamfered
// glass card, a hairline border, a lit top edge and an accent notch.
// Bind `shown`; the surface fades and settles in, and reports when it is gone.
Item {
  id: s
  property bool shown: true
  property color accent: "#ff6158"
  property color border: Qt.rgba(1, 0.38, 0.345, 0.45)
  property real cut: 16
  property bool notchRight: false
  readonly property bool gone: opacity === 0

  default property alias content: inner.data

  opacity: shown ? 1 : 0
  scale: shown ? 1 : 0.97
  Behavior on opacity { NumberAnimation { duration: Style.duration(s.shown ? 180 : 120); easing.type: Easing.OutCubic } }
  Behavior on scale { NumberAnimation { duration: Style.duration(s.shown ? 180 : 120); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }

  RectangularShadow {
    anchors.fill: parent
    offset.y: 10
    blur: 36
    spread: -4
    color: Qt.rgba(0, 0, 0, 0.6)
  }
  Chamfer {
    anchors.fill: parent
    cut: s.cut
    cutTL: !s.notchRight; cutTR: s.notchRight; cutBR: !s.notchRight; cutBL: s.notchRight
    fill: Qt.rgba(0.047, 0.039, 0.059, 0.94)
    stroke: s.border
  }
  // Lit top edge, stopping short of the cut corner.
  Rectangle {
    x: s.notchRight ? 1 : s.cut
    width: parent.width - s.cut - 1
    height: 1
    color: Qt.rgba(1, 1, 1, 0.07)
  }
  // Accent notch on the uncut top corner.
  Rectangle {
    x: s.notchRight ? 0 : parent.width - 3
    width: 3
    height: 28
    color: s.accent
  }

  Item { id: inner; anchors.fill: parent }
}

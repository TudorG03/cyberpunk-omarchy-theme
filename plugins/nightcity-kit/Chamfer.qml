import QtQuick
import QtQuick.Shapes

// A rectangle with 45-degree cut corners, the basic panel shape of the HUD.
Shape {
  id: s
  property real cut: 8
  property color fill: "transparent"
  property color stroke: "transparent"
  property real strokeWidth: 1
  property bool cutTL: true
  property bool cutTR: false
  property bool cutBR: true
  property bool cutBL: false
  readonly property real i: stroke.a > 0 ? strokeWidth / 2 : 0

  preferredRendererType: Shape.CurveRenderer

  ShapePath {
    fillColor: s.fill
    strokeColor: s.stroke
    strokeWidth: s.stroke.a > 0 ? s.strokeWidth : -1
    joinStyle: ShapePath.MiterJoin
    startX: s.i
    startY: s.cutTL ? s.cut : s.i
    PathLine { x: s.cutTL ? s.cut : s.i; y: s.i }
    PathLine { x: s.width - (s.cutTR ? s.cut : s.i); y: s.i }
    PathLine { x: s.width - s.i; y: s.cutTR ? s.cut : s.i }
    PathLine { x: s.width - s.i; y: s.height - (s.cutBR ? s.cut : s.i) }
    PathLine { x: s.width - (s.cutBR ? s.cut : s.i); y: s.height - s.i }
    PathLine { x: s.cutBL ? s.cut : s.i; y: s.height - s.i }
    PathLine { x: s.i; y: s.height - (s.cutBL ? s.cut : s.i) }
    PathLine { x: s.i; y: s.cutTL ? s.cut : s.i }
  }
}

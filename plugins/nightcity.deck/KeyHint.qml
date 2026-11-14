import QtQuick
import "../nightcity-kit"

// A boxed key, the way the game labels its controls.
Item {
  id: k
  property string key: ""
  Pal { id: pal }
  implicitWidth: label.implicitWidth + 14
  implicitHeight: 20
  width: implicitWidth
  height: implicitHeight
  Chamfer { anchors.fill: parent; cut: 4; stroke: pal.redLine; fill: pal.redFaint }
  Label {
    id: label
    anchors.centerIn: parent
    text: k.key
    color: pal.red
    font.weight: Font.Bold
    font.pixelSize: 11
    font.letterSpacing: 1
  }
}

import QtQuick
import qs.Commons
import "../nightcity-kit"

// CRAFTING: sums, unit and base conversions as blueprints; Enter copies the result.
Item {
  id: cr
  property var deck: null
  Pal { id: pal }

  readonly property bool wantsHorizontal: false
  readonly property string placeholder: "CRAFT  //  12*7   5 KM TO MI   0XFF IN BIN   30 C TO F   15% OF 240"
  readonly property var hints: result ? [["↵", "COPY RESULT"], ["ESC", "CLEAR"]] : [["↵", "LOAD RECIPE"], ["↑ ↓", "SELECT"]]

  readonly property var result: deck ? deck.craft(deck.term) : null
  readonly property var recipes: [
    ["1920*1080", "PIXELS ON A 1080P PANEL"],
    ["15% of 2077", "PERCENTAGES"],
    ["42 km to mi", "DISTANCE"],
    ["451 f to c", "TEMPERATURE"],
    ["0xff in bin", "BASE CONVERSION"],
    ["sqrt(2)*pi", "FUNCTIONS AND CONSTANTS"],
    ["16 gb to mb", "DATA"],
    ["2^16", "POWERS"]
  ]
  property int sel: 0

  function move(dx, dy) { if (!result) sel = Math.max(0, Math.min(recipes.length - 1, sel + dy)) }
  function activate(alt) {
    if (result) { deck.copy(result.output.replace(/,/g, "")); deck.sfx("ping"); return }
    deck.setQuery("=" + recipes[sel][0])
  }

  // Blueprint and output.
  Item {
    visible: cr.result !== null
    anchors.fill: parent

    Surface {
      id: blueprint
      width: parent.width * 0.4
      height: 300
      accent: pal.red
      Column {
        x: 32; y: 28
        width: parent.width - 64
        spacing: 12
        Caption { text: "BLUEPRINT  //  " + (cr.result ? cr.result.kind : ""); color: pal.red }
        Label { width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 3; text: cr.result ? cr.result.input : ""; font.pixelSize: 36; color: pal.text }
        Rectangle { width: parent.width; height: 1; color: pal.redLine }
        Caption { text: "COMPONENTS VERIFIED  //  NO EDDIES REQUIRED" }
      }
    }

    // Arrow from blueprint to output.
    Row {
      anchors.left: blueprint.right
      anchors.leftMargin: 24
      y: blueprint.height / 2 - 6
      spacing: 6
      Repeater { model: 6; Rectangle { required property int index; width: 18; height: 2; color: pal.red; opacity: 0.25 + index * 0.13 } }
      Label { text: "▶"; color: pal.red; font.pixelSize: 16; anchors.verticalCenter: parent.verticalCenter }
    }

    Surface {
      id: output
      anchors.right: parent.right
      width: parent.width * 0.48
      height: Math.max(300, outBody.implicitHeight + 56)
      accent: pal.cyan
      border: Qt.rgba(0.37, 0.96, 1, 0.45)
      Column {
        id: outBody
        x: 32; y: 28
        width: parent.width - 64
        spacing: 12
        Caption { text: "CRAFTED ITEM"; color: pal.cyan }
        Label { width: parent.width; text: cr.result ? cr.result.output : ""; color: pal.cyan; font.weight: Font.Bold; font.pixelSize: 64; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 24 }
        Rectangle { width: parent.width; height: 1; color: Qt.rgba(0.37, 0.96, 1, 0.3) }
        Repeater {
          model: cr.result ? cr.result.extra : []
          Item {
            required property var modelData
            width: outBody.width
            height: 26
            Caption { anchors.verticalCenter: parent.verticalCenter; text: modelData[0] }
            Label { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: modelData[1]; font.pixelSize: 17 }
          }
        }
        Row {
          spacing: 8
          KeyHint { key: "↵" }
          Caption { text: "COPY TO CLIPBOARD"; color: pal.red; anchors.verticalCenter: parent.verticalCenter }
        }
      }
    }
  }

  // Recipes.
  Item {
    visible: cr.result === null
    anchors.fill: parent
    Label { text: "RECIPES"; color: pal.red; font.weight: Font.Bold; font.pixelSize: 22; font.letterSpacing: 4 }
    Caption { anchors.right: parent.right; y: 8; text: "TYPE ANY SUM OR CONVERSION" }
    Rectangle { y: 36; width: parent.width; height: 1; color: pal.redLine }
    Grid {
      y: 56
      columns: 2
      columnSpacing: 18
      rowSpacing: 12
      Repeater {
        model: cr.recipes
        Item {
          id: rec
          required property var modelData
          required property int index
          readonly property bool selected: index === cr.sel
          width: (cr.width - 18) / 2
          height: 64
          Chamfer {
            anchors.fill: parent
            cut: 10
            fill: rec.selected ? Qt.rgba(1, 0.38, 0.345, 0.1) : Qt.rgba(0.06, 0.05, 0.07, 0.8)
            stroke: rec.selected ? pal.cyan : pal.redFaint
          }
          Label { x: 24; anchors.verticalCenter: parent.verticalCenter; text: rec.modelData[0]; font.pixelSize: 20 }
          Caption { anchors.right: parent.right; anchors.rightMargin: 24; anchors.verticalCenter: parent.verticalCenter; text: rec.modelData[1] }
          MouseArea { anchors.fill: parent; hoverEnabled: true; onEntered: cr.sel = rec.index; onClicked: cr.activate(false) }
        }
      }
    }
  }
}

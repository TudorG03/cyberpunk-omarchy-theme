import QtQuick
import Quickshell
import qs.Commons
import "../nightcity-kit"
import "Rarity.js" as Rarity

// INVENTORY: every app is an item; how often you use it sets its rarity.
Item {
  id: inv
  property var deck: null
  Pal { id: pal }

  readonly property bool wantsHorizontal: true
  readonly property string placeholder: "SEARCH INVENTORY  //  = CRAFT   @ MAP   / FILES   ! WEB   > RUN   + GIG   \" STASH   ~ RADIO   ? HELP"
  readonly property var hints: [["↵", "USE ITEM"], ["← → ↑ ↓", "SELECT"], ["TAB", "NEXT TAB"]]

  property int sel: 0

  function score(needle, name, extra) {
    var hay = name.toLowerCase()
    if (hay === needle) return 120
    if (hay.indexOf(needle) === 0) return 100
    var words = hay.split(/[\s\-_.]+/).filter(function(w) { return w !== "" })
    if (words.some(function(w) { return w.indexOf(needle) === 0 })) return 85
    if (needle.length >= 2 && words.map(function(w) { return w.charAt(0) }).join("").indexOf(needle) === 0) return 80
    if (hay.indexOf(needle) >= 0) return 60
    if (extra && extra.toLowerCase().indexOf(needle) >= 0) return 40
    return 0
  }

  readonly property var items: {
    var needle = deck ? deck.term.toLowerCase() : ""
    var usage = deck ? deck.usage : {}
    var list = DesktopEntries.applications.values.filter(function(e) { return !e.noDisplay })
    var out = []
    for (var i = 0; i < list.length; i++) {
      var e = list[i]
      var uses = usage[e.id] || 0
      var s = needle === "" ? 1 : score(needle, e.name, [e.genericName, e.comment, e.id].concat(e.keywords || []).join(" "))
      if (s > 0) out.push({ entry: e, uses: uses, score: s + Math.min(30, uses * 3) })
    }
    out.sort(function(a, b) { return b.score - a.score || b.uses - a.uses || a.entry.name.localeCompare(b.entry.name) })
    return out
  }
  onItemsChanged: sel = 0

  readonly property var current: items[sel] || null
  readonly property int cols: Math.max(1, Math.floor((grid.width + 14) / grid.cellWidth))

  function move(dx, dy) {
    if (items.length === 0) return
    sel = Math.max(0, Math.min(items.length - 1, sel + dx + dy * cols))
    grid.positionViewAtIndex(sel, GridView.Contain)
  }
  function activate(alt) {
    if (!current) return
    var entry = current.entry
    deck.recordUse(entry.id)
    deck.dismiss(function() { entry.execute() })
  }

  GridView {
    id: grid
    width: parent.width - detail.width - 40
    height: parent.height
    clip: true
    cellWidth: 150
    cellHeight: 168
    model: inv.items
    boundsBehavior: Flickable.StopAtBounds

    delegate: Item {
      id: tile
      required property var modelData
      required property int index
      readonly property bool selected: index === inv.sel
      readonly property var tier: Rarity.of(modelData.uses)
      width: 136
      height: 154

      Chamfer {
        anchors.fill: parent
        cut: 12
        fill: tile.selected ? Qt.rgba(1, 0.38, 0.345, 0.12) : Qt.rgba(0.06, 0.05, 0.07, 0.9)
        stroke: tile.selected ? pal.cyan : (tileMouse.containsMouse ? pal.red : Qt.rgba(1, 0.38, 0.345, 0.22))
      }
      // Rarity: a lit strip along the bottom and a faint wash behind the icon.
      Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 22
        width: 76; height: 76
        radius: 38
        color: tile.tier.color
        opacity: tile.modelData.uses > 0 ? 0.08 : 0
      }
      Rectangle { x: 12; y: parent.height - 4; width: parent.width - 24; height: 2; color: tile.tier.color; opacity: tile.modelData.uses > 0 ? 0.9 : 0.25 }

      Image {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 28
        width: 64; height: 64
        sourceSize: Qt.size(128, 128)
        source: Quickshell.iconPath(tile.modelData.entry.icon || "application-x-executable", "application-x-executable")
        smooth: true
        asynchronous: true
      }
      Label {
        x: 10
        y: 108
        width: parent.width - 20
        horizontalAlignment: Text.AlignHCenter
        text: tile.modelData.entry.name
        color: tile.selected ? pal.text : Qt.rgba(0.925, 0.894, 0.855, 0.82)
        font.pixelSize: 14
      }
      Caption {
        visible: tile.modelData.uses > 0
        anchors.right: parent.right
        anchors.rightMargin: 10
        y: 8
        text: "×" + tile.modelData.uses
        color: tile.tier.color
        font.pixelSize: 10
      }

      MouseArea {
        id: tileMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: inv.sel = tile.index
        onClicked: inv.activate(false)
      }
    }
  }

  // Item card.
  Surface {
    id: detail
    anchors.right: parent.right
    width: 440
    height: Math.min(parent.height, cardBody.implicitHeight + 48)
    visible: inv.current !== null
    accent: inv.current ? Rarity.of(inv.current.uses).color : pal.red

    Column {
      id: cardBody
      x: 28; y: 26
      width: parent.width - 56
      spacing: 14

      Image {
        width: 96; height: 96
        sourceSize: Qt.size(192, 192)
        source: inv.current ? Quickshell.iconPath(inv.current.entry.icon || "application-x-executable", "application-x-executable") : ""
      }
      Column {
        width: parent.width
        spacing: 2
        Label { width: parent.width; text: inv.current ? inv.current.entry.name : ""; font.weight: Font.Bold; font.pixelSize: 30 }
        Caption {
          text: inv.current ? Rarity.of(inv.current.uses).name + "  //  " + (inv.current.entry.genericName || "APPLICATION") : ""
          color: inv.current ? Rarity.of(inv.current.uses).color : pal.red
          font.pixelSize: 12
        }
      }
      Rectangle { width: parent.width; height: 1; color: pal.redLine }
      Label {
        width: parent.width
        visible: text !== ""
        text: inv.current ? (inv.current.entry.comment || "") : ""
        color: pal.textDim
        wrapMode: Text.Wrap
        maximumLineCount: 4
        font.pixelSize: 15
      }
      Repeater {
        model: inv.current ? [
          ["USES", String(inv.current.uses)],
          ["TIER", Rarity.of(inv.current.uses).name],
          ["CATEGORY", (inv.current.entry.categories || []).filter(function(c) { return c && c.indexOf("X-") !== 0 })[0] || "--"],
          ["ID", inv.current.entry.id]
        ] : []
        Item {
          required property var modelData
          width: cardBody.width
          height: 18
          Caption { text: modelData[0] }
          Caption { anchors.right: parent.right; width: parent.width * 0.6; horizontalAlignment: Text.AlignRight; elide: Text.ElideMiddle; text: modelData[1]; color: pal.text; font.letterSpacing: 0.6; font.capitalization: Font.MixedCase }
        }
      }
      Rectangle { width: parent.width; height: 1; color: pal.redLine }
      Row {
        spacing: 8
        KeyHint { key: "↵" }
        Caption { text: "USE ITEM"; color: pal.red; anchors.verticalCenter: parent.verticalCenter }
      }
    }
  }

  Label {
    visible: inv.items.length === 0
    anchors.centerIn: grid
    text: "NO ITEMS MATCH"
    color: pal.redDim
    font.pixelSize: 22
    font.letterSpacing: 4
  }
}

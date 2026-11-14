import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import "../nightcity-kit"
import "HelpData.js" as HelpData

// HELP: every Night City shortcut and option, plus all described Hyprland
// keybindings, fuzzy searchable. Enter runs an entry that has an action.
Item {
  id: h
  property var deck: null
  Pal { id: pal }

  readonly property bool wantsHorizontal: false
  readonly property string placeholder: "SEARCH HELP  //  TRY  SCAN   SCREENSHOT   VOLUME   CLIPBOARD   SUPER SHIFT"
  readonly property var hints: current && current.cmd ? [["↵", "RUN IT"], ["↑ ↓", "SELECT"]] : [["↑ ↓", "SELECT"], ["TYPE", "FUZZY SEARCH"]]

  readonly property var categories: ["NIGHT CITY KEYS", "DECK", "BAR", "COMMANDS", "KEYBINDINGS"]
  property var binds: []
  readonly property var all: HelpData.entries(deck ? deck.themeBin : "").concat(binds)

  readonly property var results: {
    var q = deck ? deck.term : ""
    var out = []
    for (var i = 0; i < all.length; i++) {
      var s = HelpData.score(all[i], q)
      if (s > 0) out.push({ e: all[i], s: s, order: categories.indexOf(all[i].cat) * 1000 + i })
    }
    if (q === "") out.sort(function(a, b) { return a.order - b.order })
    else out.sort(function(a, b) { return b.s - a.s || a.order - b.order })
    return out.map(function(r) { return r.e })
  }
  onResultsChanged: sel = 0

  property int sel: 0
  readonly property var current: results[sel] || null

  Process {
    id: bindsProc
    command: ["hyprctl", "binds", "-j"]
    stdout: StdioCollector { onStreamFinished: { try { h.binds = HelpData.fromBinds(JSON.parse(text)) } catch (e) { h.binds = [] } } }
  }
  Connections {
    target: h.deck
    function onOpenedChanged() { if (h.deck.opened && h.binds.length === 0) bindsProc.running = true }
  }
  Component.onCompleted: bindsProc.running = true

  function move(dx, dy) {
    sel = Math.max(0, Math.min(results.length - 1, sel + dy))
    list.positionViewAtIndex(sel, ListView.Contain)
  }
  function activate(alt) {
    if (!current || !current.cmd) return
    var cmd = current.cmd
    deck.dismiss(function() { deck.run(cmd) })
  }

  component Keys_: Row {
    property var keys: []
    property int size: 12
    spacing: 4
    Repeater {
      model: parent.keys
      Item {
        required property var modelData
        width: kl.implicitWidth + 16
        height: parent.size + 12
        Chamfer { anchors.fill: parent; cut: 4; stroke: pal.redLine; fill: pal.redFaint }
        Label { id: kl; anchors.centerIn: parent; text: modelData; color: pal.red; font.weight: Font.Bold; font.pixelSize: parent.parent.size; font.letterSpacing: 0.6 }
      }
    }
  }

  Label { text: (h.deck && h.deck.term !== "") ? "MATCHES" : "FIELD MANUAL"; color: pal.red; font.weight: Font.Bold; font.pixelSize: 22; font.letterSpacing: 4 }
  Caption { x: list.width - implicitWidth; y: 8; text: h.results.length + " ENTRIES  //  " + h.binds.length + " KEYBINDINGS READ FROM HYPRLAND" }
  Rectangle { y: 36; width: list.width; height: 1; color: pal.redLine }

  ListView {
    id: list
    y: 52
    width: parent.width - card.width - 40
    height: parent.height - y
    clip: true
    spacing: 2
    model: h.results
    delegate: Item {
      id: row
      required property var modelData
      required property int index
      readonly property bool selected: index === h.sel
      readonly property bool firstOfCat: index === 0 || h.results[index - 1].cat !== modelData.cat
      width: list.width
      height: firstOfCat && h.deck && h.deck.term === "" ? 82 : 46

      Caption {
        visible: row.firstOfCat && h.deck && h.deck.term === ""
        y: 12
        text: row.modelData.cat
        color: pal.yellow
        font.pixelSize: 12
        font.letterSpacing: 3
      }
      Item {
        anchors.bottom: parent.bottom
        width: parent.width
        height: 44
        Rectangle { anchors.fill: parent; color: row.selected ? Qt.rgba(1, 0.38, 0.345, 0.1) : "transparent" }
        Rectangle { width: 2; height: parent.height; color: row.selected ? pal.cyan : pal.redFaint }
        Keys_ { x: 16; anchors.verticalCenter: parent.verticalCenter; keys: row.modelData.keys; width: 300 }
        Label { x: 330; width: parent.width * 0.32; anchors.verticalCenter: parent.verticalCenter; text: row.modelData.title; font.pixelSize: 16 }
        Label {
          x: 350 + parent.width * 0.32
          width: parent.width - x - 120
          anchors.verticalCenter: parent.verticalCenter
          text: row.modelData.desc
          color: pal.textDim
          font.pixelSize: 14
        }
        Caption {
          visible: !!row.modelData.cmd
          anchors.right: parent.right
          anchors.rightMargin: 14
          anchors.verticalCenter: parent.verticalCenter
          text: "↵ RUN"
          color: row.selected ? pal.cyan : pal.redDim
        }
      }
      MouseArea { anchors.fill: parent; hoverEnabled: true; onEntered: h.sel = row.index; onClicked: h.activate(false) }
    }
  }

  Label {
    visible: h.results.length === 0
    anchors.centerIn: list
    text: "NO ENTRY MATCHES"
    color: pal.redDim
    font.pixelSize: 22
    font.letterSpacing: 4
  }

  Surface {
    id: card
    anchors.right: parent.right
    width: 460
    height: cardBody.implicitHeight + 52
    visible: h.current !== null
    accent: h.current && h.current.cmd ? pal.cyan : pal.red
    Column {
      id: cardBody
      x: 28; y: 26
      width: parent.width - 56
      spacing: 14
      Caption { text: h.current ? h.current.cat : ""; color: pal.yellow }
      Keys_ { keys: h.current ? h.current.keys : []; size: 16 }
      Label { width: parent.width; wrapMode: Text.Wrap; text: h.current ? h.current.title : ""; font.weight: Font.Bold; font.pixelSize: 28 }
      Rectangle { width: parent.width; height: 1; color: pal.redLine }
      Label {
        width: parent.width
        visible: text !== ""
        wrapMode: Text.Wrap
        text: h.current ? h.current.desc : ""
        color: pal.textDim
        font.pixelSize: 16
      }
      Row {
        visible: h.current && !!h.current.cmd
        spacing: 8
        KeyHint { key: "↵" }
        Caption { text: "RUN IT NOW"; color: pal.cyan; anchors.verticalCenter: parent.verticalCenter }
      }
    }
  }
}

import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import "../nightcity-kit"

// STASH: clipboard history, sorted into links, paths, code, colours, text and images.
// Enter copies, Ctrl+Enter pastes straight into the window underneath.
Item {
  id: st
  property var deck: null
  Pal { id: pal }

  readonly property bool wantsHorizontal: false
  readonly property string placeholder: "SEARCH THE STASH  //  EVERYTHING YOU COPIED"
  readonly property var hints: [["↵", "COPY"], ["CTRL ↵", "PASTE INTO WINDOW"], ["↑ ↓", "SELECT"]]

  property var history: []
  property int sel: 0

  function kind(e) {
    if (e.type === "image") return "IMAGE"
    var t = String(e.text || "").trim()
    if (/^https?:\/\/\S+$/.test(t)) return "LINK"
    if (/^#?[0-9a-f]{6}([0-9a-f]{2})?$/i.test(t) || /^rgba?\(/i.test(t)) return "COLOR"
    if (/^(~|\/)[^\s]*$/.test(t)) return "PATH"
    if (/[{};]\s*$|^\s*(sudo |git |cd |ls |cat |echo |npm |omarchy|hyprctl|systemctl|ssh |curl |docker |pacman |yay |newgrp |\.\/|~\/\S+ --)|\n\s+\S/m.test(t)) return "CODE"
    return "TEXT"
  }
  function color(k) {
    return { IMAGE: pal.cyan, LINK: pal.cyan, COLOR: pal.yellow, PATH: pal.green, CODE: pal.red, TEXT: pal.textDim }[k] || pal.textDim
  }
  function oneLine(t) { return String(t || "").replace(/\s+/g, " ").trim() }

  readonly property var rows: {
    var needle = deck ? deck.term.toLowerCase() : ""
    var out = []
    for (var i = 0; i < history.length && out.length < 200; i++) {
      var e = history[i]
      var k = kind(e)
      var hay = (e.type === "image" ? "image picture screenshot " + (e.capturedAt || "") : String(e.text)).toLowerCase() + " " + k.toLowerCase()
      if (needle === "" || hay.indexOf(needle) >= 0) out.push({ e: e, k: k, index: i })
    }
    return out
  }
  onRowsChanged: sel = 0
  readonly property var current: rows[sel] || null

  FileView {
    id: file
    path: Quickshell.env("HOME") + "/.local/state/omarchy/clipboard-history.json"
    printErrors: false
    onLoaded: { try { st.history = JSON.parse(text()) } catch (e) { st.history = [] } }
  }
  Connections {
    target: st.deck
    function onOpenedChanged() { if (st.deck.opened) file.reload() }
  }

  function move(dx, dy) {
    sel = Math.max(0, Math.min(rows.length - 1, sel + dy))
    list.positionViewAtIndex(sel, ListView.Contain)
  }
  function activate(paste) {
    var r = current
    if (!r) return
    if (r.e.type === "image") {
      var p = r.e.path
      deck.dismiss(function() { deck.run(["sh", "-c", "wl-copy --type \"$2\" < \"$1\"", "_", p, r.e.mime || "image/png"]) })
    } else if (paste) {
      var i = String(r.index)
      deck.dismiss(function() { deck.run(["omarchy-clipboard-paste-text", "--shift-insert", "--history-index", i]) })
    } else {
      deck.copy(r.e.text)
      deck.sfx("ping")
    }
  }

  Label { text: "STASH"; color: pal.red; font.weight: Font.Bold; font.pixelSize: 22; font.letterSpacing: 4 }
  Caption { x: list.width - implicitWidth; y: 8; text: st.rows.length + " OF " + st.history.length + " ITEMS" }
  Rectangle { y: 36; width: list.width; height: 1; color: pal.redLine }

  ListView {
    id: list
    y: 52
    width: parent.width - card.width - 40
    height: parent.height - y
    clip: true
    spacing: 2
    model: st.rows
    delegate: Item {
      id: row
      required property var modelData
      required property int index
      readonly property bool selected: index === st.sel
      width: list.width
      height: modelData.k === "IMAGE" ? 72 : 44
      Rectangle { anchors.fill: parent; color: row.selected ? Qt.rgba(1, 0.38, 0.345, 0.1) : "transparent" }
      Rectangle { width: 2; height: parent.height; color: row.selected ? pal.cyan : pal.redFaint }
      Caption { x: 18; width: 80; anchors.verticalCenter: parent.verticalCenter; text: row.modelData.k; color: st.color(row.modelData.k) }
      Rectangle {
        visible: row.modelData.k === "COLOR"
        x: 100; width: 18; height: 18; anchors.verticalCenter: parent.verticalCenter
        color: visible ? (String(row.modelData.e.text).trim().charAt(0) === "#" || /^rgb/i.test(String(row.modelData.e.text).trim()) ? String(row.modelData.e.text).trim() : "#" + String(row.modelData.e.text).trim()) : "transparent"
        border.color: pal.redLine
      }
      Image {
        visible: row.modelData.k === "IMAGE"
        x: 100; y: 6; height: 60; width: 107
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize: Qt.size(214, 120)
        source: visible ? "file://" + row.modelData.e.path : ""
      }
      Label {
        x: row.modelData.k === "IMAGE" ? 224 : (row.modelData.k === "COLOR" ? 130 : 100)
        width: parent.width - x - 20
        anchors.verticalCenter: parent.verticalCenter
        text: row.modelData.k === "IMAGE" ? "IMAGE  //  " + (row.modelData.e.capturedAt || "") : st.oneLine(row.modelData.e.text)
        font.family: row.modelData.k === "CODE" || row.modelData.k === "PATH" ? "monospace" : pal.display
        font.pixelSize: row.modelData.k === "CODE" || row.modelData.k === "PATH" ? 13 : 15
      }
      MouseArea { anchors.fill: parent; hoverEnabled: true; onEntered: st.sel = row.index; onClicked: st.activate(false) }
    }
  }

  Label {
    visible: st.rows.length === 0
    anchors.centerIn: list
    text: st.history.length ? "NOTHING MATCHES" : "STASH IS EMPTY"
    color: pal.redDim
    font.pixelSize: 22
    font.letterSpacing: 4
  }

  Surface {
    id: card
    anchors.right: parent.right
    width: 520
    height: Math.min(parent.height, cardBody.implicitHeight + 52)
    visible: st.current !== null
    accent: st.current ? st.color(st.current.k) : pal.red
    clip: true
    Column {
      id: cardBody
      x: 28; y: 26
      width: parent.width - 56
      spacing: 12
      Caption { text: st.current ? st.current.k + "  //  ITEM " + (st.current.index + 1) : ""; color: st.current ? st.color(st.current.k) : pal.red }
      Image {
        visible: st.current && st.current.k === "IMAGE"
        width: parent.width
        height: visible ? 300 : 0
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        sourceSize: Qt.size(928, 600)
        source: visible ? "file://" + st.current.e.path : ""
      }
      Text {
        visible: st.current && st.current.k !== "IMAGE"
        width: parent.width
        textFormat: Text.PlainText
        renderType: Text.NativeRendering
        wrapMode: Text.WrapAnywhere
        maximumLineCount: 22
        elide: Text.ElideRight
        text: st.current && st.current.k !== "IMAGE" ? String(st.current.e.text) : ""
        color: pal.text
        font.family: st.current && (st.current.k === "CODE" || st.current.k === "PATH") ? "monospace" : pal.display
        font.pixelSize: st.current && (st.current.k === "CODE" || st.current.k === "PATH") ? 13 : 16
      }
      Rectangle { width: parent.width; height: 1; color: pal.redLine }
      Caption {
        text: st.current ? (st.current.k === "IMAGE" ? String(st.current.e.mime || "image") : String(st.current.e.text).length + " CHARACTERS  //  " + String(st.current.e.text).split("\n").length + " LINES") : ""
      }
      Row {
        spacing: 8
        KeyHint { key: "↵" }
        Caption { text: "COPY"; color: pal.red; anchors.verticalCenter: parent.verticalCenter }
        Item { width: 12; height: 1 }
        KeyHint { key: "CTRL ↵"; visible: st.current && st.current.k !== "IMAGE" }
        Caption { visible: st.current && st.current.k !== "IMAGE"; text: "PASTE"; color: pal.red; anchors.verticalCenter: parent.verticalCenter }
      }
    }
  }
}

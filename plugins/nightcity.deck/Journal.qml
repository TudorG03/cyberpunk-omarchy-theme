import QtQuick
import Quickshell
import qs.Commons
import "../nightcity-kit"

// JOURNAL: gigs (Omarchy reminders) and messages (notification history).
// Type "25 deliver the shard" and press Enter to post a new gig.
Item {
  id: j
  property var deck: null
  Pal { id: pal }

  readonly property bool wantsHorizontal: true
  readonly property string placeholder: "FILTER MESSAGES  //  TYPE  25 CALL MOM  TO POST A GIG"
  readonly property var hints: col === 0
    ? [["↵", newGig ? "POST GIG" : "-"], ["← →", "COLUMN"], ["↑ ↓", "SELECT"]]
    : [["↵", "COPY MESSAGE"], ["← →", "COLUMN"], ["↑ ↓", "SELECT"]]

  property int col: 0
  property int sel: 0

  readonly property var newGig: {
    var m = (deck ? deck.term : "").match(/^(\d+)\s*(?:m|min|mins|minutes)?\s+(.+)$/i)
    return m ? { minutes: Number(m[1]), text: m[2] } : null
  }
  readonly property var gigRows: (newGig ? [{ fresh: true, label: newGig.text, minutes: newGig.minutes }] : []).concat(deck ? deck.gigs : [])
  readonly property var messageRows: {
    var needle = deck && !newGig ? deck.term.toLowerCase() : ""
    var rows = deck ? deck.messages : []
    if (needle === "") return rows
    return rows.filter(function(m) { return ((m.app || "") + " " + (m.summary || "") + " " + (m.body || "")).toLowerCase().indexOf(needle) >= 0 })
  }
  readonly property var rows: col === 0 ? gigRows : messageRows

  onGigRowsChanged: if (col === 0) sel = 0
  onMessageRowsChanged: if (col === 1) sel = 0

  function ago(ts) {
    if (!ts) return ""
    var ms = ts > 1e12 ? ts : ts * 1000
    var m = Math.floor((Date.now() - ms) / 60000)
    if (m < 1) return "NOW"
    if (m < 60) return m + "M AGO"
    if (m < 1440) return Math.floor(m / 60) + "H AGO"
    return Math.floor(m / 1440) + "D AGO"
  }
  function plain(text) { return String(text || "").replace(/<[^>]*>/g, "").replace(/\s+/g, " ").trim() }

  function move(dx, dy) {
    if (dx !== 0) { col = Math.max(0, Math.min(1, col + dx)); sel = 0; return }
    sel = Math.max(0, Math.min(rows.length - 1, sel + dy))
    ;(col === 0 ? gigList : msgList).positionViewAtIndex(sel, ListView.Contain)
  }
  function activate(alt) {
    var row = rows[sel]
    if (!row) return
    if (col === 0 && row.fresh) {
      deck.run(["omarchy-reminder", String(row.minutes), row.label])
      deck.sfx("ping")
      deck.setQuery("")
      gigTimer.restart()
    } else if (col === 1) {
      deck.copy(plain(row.body) || plain(row.summary))
    }
  }
  Timer { id: gigTimer; interval: 600; onTriggered: deck.refresh() }

  component Column_: Item {
    property string title: ""
    property string meta: ""
    property bool focused: false
    Label { text: parent.title; color: parent.focused ? pal.red : pal.redDim; font.weight: Font.Bold; font.pixelSize: 22; font.letterSpacing: 4 }
    Caption { anchors.right: parent.right; y: 8; text: parent.meta }
    Rectangle { y: 36; width: parent.width; height: 1; color: parent.focused ? pal.red : pal.redLine }
  }

  // Gigs.
  Column_ {
    id: gigHead
    width: parent.width * 0.38
    height: 40
    title: "ACTIVE GIGS"
    meta: (j.deck ? j.deck.gigs.length : 0) + " ONGOING"
    focused: j.col === 0
  }
  ListView {
    id: gigList
    y: 56
    width: gigHead.width
    height: parent.height - y
    clip: true
    spacing: 10
    model: j.gigRows
    delegate: Item {
      id: gig
      required property var modelData
      required property int index
      readonly property bool selected: j.col === 0 && index === j.sel
      width: gigList.width
      height: 74
      Chamfer {
        anchors.fill: parent
        cut: 10
        fill: gig.selected ? Qt.rgba(1, 0.38, 0.345, 0.1) : Qt.rgba(0.06, 0.05, 0.07, 0.8)
        stroke: gig.selected ? pal.cyan : pal.redFaint
      }
      Rectangle { x: 0; y: 10; width: 3; height: parent.height - 20; color: gig.modelData.fresh ? pal.cyan : (gig.index === (j.newGig ? 1 : 0) ? pal.yellow : pal.red) }
      Column {
        x: 22
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - 44
        spacing: 2
        Caption {
          text: gig.modelData.fresh ? "NEW GIG  //  " + gig.modelData.minutes + " MIN  //  PRESS ↵ TO POST" : "DUE " + gig.modelData.atTime + "  //  " + gig.modelData.remaining + " LEFT"
          color: gig.modelData.fresh ? pal.cyan : pal.red
        }
        Label { width: parent.width; text: String(gig.modelData.label || "").toUpperCase(); font.weight: Font.Bold; font.pixelSize: 19 }
      }
      MouseArea { anchors.fill: parent; onClicked: { j.col = 0; j.sel = gig.index; j.activate(false) } }
    }
  }
  Column {
    visible: j.gigRows.length === 0
    y: 80
    width: gigHead.width
    spacing: 8
    Label { text: "NO ACTIVE GIGS"; color: pal.redDim; font.pixelSize: 20; font.letterSpacing: 3 }
    Caption { text: "TYPE  25 DELIVER THE SHARD  AND PRESS ↵" }
  }

  // Messages.
  Column_ {
    id: msgHead
    x: parent.width * 0.42
    width: parent.width * 0.58
    height: 40
    title: "MESSAGES"
    meta: j.messageRows.length + " RECEIVED"
    focused: j.col === 1
  }
  ListView {
    id: msgList
    x: msgHead.x
    y: 56
    width: msgHead.width
    height: parent.height - y
    clip: true
    spacing: 6
    model: j.messageRows
    delegate: Item {
      id: msg
      required property var modelData
      required property int index
      readonly property bool selected: j.col === 1 && index === j.sel
      width: msgList.width
      height: 66
      Rectangle { anchors.fill: parent; color: msg.selected ? Qt.rgba(1, 0.38, 0.345, 0.1) : "transparent" }
      Rectangle { width: 2; height: parent.height; color: msg.selected ? pal.cyan : pal.redFaint }
      Column {
        x: 18
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - 150
        spacing: 1
        Caption { text: msg.modelData.app || "SYSTEM"; color: pal.red }
        Label { width: parent.width; text: j.plain(msg.modelData.summary); font.weight: Font.Bold; font.pixelSize: 16 }
        Label { width: parent.width; text: j.plain(msg.modelData.body); color: pal.textDim; font.pixelSize: 14 }
      }
      Caption { anchors.right: parent.right; anchors.rightMargin: 12; y: 10; text: j.ago(msg.modelData.ts) }
      MouseArea { anchors.fill: parent; onClicked: { j.col = 1; j.sel = msg.index } onDoubleClicked: j.activate(false) }
    }
  }
}

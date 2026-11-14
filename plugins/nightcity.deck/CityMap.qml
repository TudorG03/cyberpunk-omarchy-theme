import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.Commons
import "../nightcity-kit"
import "../nightcity-kit/Districts.js" as Districts

// MAP: workspaces 1-10 as Night City districts with the windows inside them.
// Type to track a window across the city instead.
Item {
  id: m
  property var deck: null
  Pal { id: pal }

  readonly property bool wantsHorizontal: deck ? deck.term === "" : true
  readonly property string placeholder: "TRACK A TARGET  //  TYPE AN APP OR WINDOW TITLE"
  readonly property var hints: tracking
    ? [["↵", "FAST TRAVEL TO TARGET"], ["↑ ↓", "SELECT"]]
    : [["↵", "FAST TRAVEL"], ["← → ↑ ↓", "SELECT DISTRICT"]]

  property int sel: 0
  readonly property bool tracking: deck ? deck.term !== "" : false

  function windowsIn(ws) {
    return (deck ? deck.clients : []).filter(function(c) { return c.workspace.id === ws })
  }
  function appName(c) {
    var id = String(c.class || "")
    var web = id.match(/^(?:chrome|chromium|brave)-(?:www\.|web\.)?([^._]+)/)
    return (web ? web[1] : id.split(".").pop() || c.title || "?").toUpperCase()
  }
  readonly property var targets: {
    if (!tracking) return []
    var needle = deck.term.toLowerCase()
    return deck.clients.filter(function(c) { return (String(c.class) + " " + String(c.title)).toLowerCase().indexOf(needle) >= 0 })
  }
  onTargetsChanged: if (tracking) sel = 0
  onTrackingChanged: sel = tracking ? 0 : Math.max(0, (deck ? deck.activeWs : 1) - 1) % 10

  function move(dx, dy) {
    if (tracking) { sel = Math.max(0, Math.min(targets.length - 1, sel + dy)); return }
    var c = sel % 5 + dx, r = Math.floor(sel / 5) + dy
    c = Math.max(0, Math.min(4, c)); r = Math.max(0, Math.min(1, r))
    sel = r * 5 + c
  }
  function activate(alt) {
    if (tracking) {
      var t = targets[sel]
      if (!t) return
      var address = t.address
      deck.dismiss(function() { Hyprland.dispatch("hl.dsp.focus({ window = \"address:" + address + "\" })") })
    } else {
      var ws = sel + 1
      deck.dismiss(function() { Hyprland.dispatch("hl.dsp.focus({ workspace = \"" + ws + "\" })") })
    }
  }

  Connections {
    target: m.deck
    function onOpenedChanged() { if (m.deck.opened && !m.tracking) m.sel = Math.max(0, m.deck.activeWs - 1) % 10 }
  }

  // District grid.
  Item {
    id: mapArea
    visible: !m.tracking
    anchors.fill: parent

    // Faint street grid under the districts.
    Repeater {
      model: 9
      Rectangle { x: mapArea.width * (index + 1) / 10; width: 1; height: mapArea.height; color: pal.redFaint }
    }
    Rectangle { y: mapArea.height / 2; width: mapArea.width; height: 1; color: pal.redFaint }

    Grid {
      id: districts
      columns: 5
      spacing: 18
      readonly property real cw: (mapArea.width - 4 * spacing) / 5
      readonly property real ch: (mapArea.height - spacing) / 2

      Repeater {
        model: 10
        Item {
          id: d
          required property int index
          readonly property int ws: index + 1
          readonly property var name: Districts.forWorkspace(ws)
          readonly property var wins: m.windowsIn(ws)
          readonly property bool here: m.deck && m.deck.activeWs === ws
          readonly property bool selected: m.sel === index
          width: districts.cw
          height: districts.ch

          Chamfer {
            anchors.fill: parent
            cut: 22
            cutTL: d.index % 2 === 0; cutTR: d.index % 2 === 1; cutBR: d.index % 2 === 0; cutBL: d.index % 2 === 1
            fill: d.selected ? Qt.rgba(1, 0.38, 0.345, 0.10) : (d.wins.length > 0 ? Qt.rgba(0.07, 0.05, 0.07, 0.88) : Qt.rgba(0.04, 0.035, 0.05, 0.7))
            stroke: d.selected ? pal.red : (d.here ? Qt.rgba(0.37, 0.96, 1, 0.6) : pal.redFaint)
          }

          Column {
            x: 26; y: 22
            width: parent.width - 52
            spacing: 2
            Caption { text: "DISTRICT " + (d.ws < 10 ? "0" + d.ws : d.ws); color: d.here ? pal.cyan : pal.redDim }
            Label { width: parent.width; text: d.name[0]; color: d.selected ? pal.red : (d.wins.length ? pal.text : pal.textDim); font.weight: Font.Bold; font.pixelSize: 30; font.letterSpacing: 2 }
            Caption { text: d.name[1]; color: pal.redDim }
          }

          Column {
            x: 26
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 24
            width: parent.width - 52
            spacing: 6
            Repeater {
              model: d.wins.slice(0, 6)
              Row {
                required property var modelData
                spacing: 10
                Rectangle { width: 7; height: 7; rotation: 45; antialiasing: true; color: d.here ? pal.cyan : pal.red; anchors.verticalCenter: parent.verticalCenter }
                Label { text: m.appName(modelData); width: d.width - 80; font.pixelSize: 15; color: pal.text; opacity: 0.9 }
              }
            }
            Caption { visible: d.wins.length > 6; text: "+" + (d.wins.length - 6) + " MORE" }
            Caption { visible: d.wins.length === 0; text: "NO ACTIVITY"; color: Qt.rgba(1, 0.38, 0.345, 0.3) }
          }

          // You are here.
          Row {
            visible: d.here
            anchors.right: parent.right
            anchors.rightMargin: 24
            y: 26
            spacing: 8
            Rectangle { width: 9; height: 9; radius: 5; color: pal.cyan; anchors.verticalCenter: parent.verticalCenter
              SequentialAnimation on opacity { loops: Animation.Infinite; NumberAnimation { to: 0.3; duration: 700 } NumberAnimation { to: 1; duration: 700 } } }
            Caption { text: "YOU ARE HERE"; color: pal.cyan }
          }

          MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: m.sel = d.index
            onClicked: m.activate(false)
          }
        }
      }
    }
  }

  // Target tracking.
  ListView {
    id: targetList
    visible: m.tracking
    anchors.fill: parent
    clip: true
    spacing: 8
    model: m.targets
    header: Item {
      width: targetList.width
      height: 54
      Label { text: "TARGETS TRACKED"; color: pal.red; font.weight: Font.Bold; font.pixelSize: 22; font.letterSpacing: 4 }
      Caption { anchors.right: parent.right; y: 8; text: m.targets.length + " MATCHES" }
    }
    delegate: Item {
      id: t
      required property var modelData
      required property int index
      readonly property bool selected: index === m.sel
      width: targetList.width
      height: 62
      Chamfer {
        anchors.fill: parent
        cut: 10
        fill: t.selected ? Qt.rgba(1, 0.38, 0.345, 0.1) : Qt.rgba(0.06, 0.05, 0.07, 0.8)
        stroke: t.selected ? pal.cyan : pal.redFaint
      }
      Rectangle { x: 22; width: 9; height: 9; rotation: 45; antialiasing: true; color: t.selected ? pal.cyan : pal.red; anchors.verticalCenter: parent.verticalCenter }
      Column {
        x: 48
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - 420
        spacing: 1
        Label { width: parent.width; text: m.appName(t.modelData); font.weight: Font.Bold; font.pixelSize: 18 }
        Label { width: parent.width; text: t.modelData.title || ""; color: pal.textDim; font.pixelSize: 14 }
      }
      Caption {
        anchors.right: parent.right
        anchors.rightMargin: 24
        anchors.verticalCenter: parent.verticalCenter
        text: Districts.forWorkspace(t.modelData.workspace.id).join("  //  ")
        color: pal.red
      }
      MouseArea { anchors.fill: parent; onClicked: { m.sel = t.index; m.activate(false) } }
    }
  }
}

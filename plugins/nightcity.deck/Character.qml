import QtQuick
import Quickshell
import qs.Commons
import "../nightcity-kit"

// CHARACTER: attributes read off the hardware, and a perk tree whose nodes
// are real toggles. The last row jacks out (lock, suspend, log out, reboot, power off),
// and asks for a second Enter before it does anything.
Item {
  id: c
  property var deck: null
  Pal { id: pal }

  readonly property bool wantsHorizontal: true
  readonly property string placeholder: "CHARACTER  //  ← → ↑ ↓ TO PICK A PERK,  ↵ TO TOGGLE IT"
  readonly property var hints: row === 3
    ? [["↵", armed === sel ? "CONFIRM" : "ARM"], ["← →", "SELECT"], ["↑", "PERKS"]]
    : [["↵", "TOGGLE PERK"], ["← → ↑ ↓", "SELECT"]]

  readonly property var st: deck ? deck.stats : ({})
  readonly property var on: deck ? deck.perks : ({})

  function lvl(x) { return Math.max(1, Math.min(20, Math.round(x))) }
  readonly property var attributes: [
    { name: "BODY", level: lvl(Number(String(st.cpu || "4").split(" ")[0]) * 2), detail: String(st.cpu || "").split(" ").slice(1, 5).join(" ") },
    { name: "REFLEXES", level: lvl(Number(st.hz || 60) / 9), detail: (st.hz || "--") + " HZ DISPLAY" },
    { name: "TECHNICAL", level: lvl(Number(st.pkgs || 0) / 60), detail: (st.pkgs || "--") + " PACKAGES  //  " + (st.kernel || "") },
    { name: "INTELLIGENCE", level: lvl(Number(st.ram || 8) / 3), detail: (st.ram || "--") + " GB NEURAL RAM" },
    { name: "COOL", level: lvl(20 - (Number(st.temp || 50) - 35) / 3), detail: (st.temp || "--") + "°C CORE TEMP" }
  ]

  readonly property string bin: deck ? deck.themeBin : ""
  readonly property var branches: [
    { name: "OPTICS", perks: [
      { id: "optics", name: "OPTICS FILTER", glyph: "󰛐", desc: "Scanlines, chromatic edges and a red vignette over the whole screen.", cmd: [bin + "nc-optics", "toggle"] },
      { id: "crt", name: "CRT GLOW", glyph: "󰍹", desc: "A soft halo and scanlines inside every terminal.", cmd: [bin + "nc-crt"] } ] },
    { name: "AUDIO", perks: [
      { id: "sfx", name: "AUDIO FEEDBACK", glyph: "󰕾", desc: "HUD blips on workspace switches, pings on messages, the scanner sweep.", cmd: [bin + "nc-sfx"] },
      { id: "dnd", name: "GHOST PROTOCOL", glyph: "󰂛", desc: "Do Not Disturb. Messages wait silently in the journal.", cmd: ["omarchy-shell", "notifications", "toggleDnd"] } ] },
    { name: "HUD", perks: [
      { id: "districts", name: "DISTRICT BANNERS", glyph: "󰆋", desc: "Name the district every time you arrive on a workspace.", cmd: [bin + "nc-districts"] },
      { id: "gaps", name: "BREATHING ROOM", glyph: "󰕰", desc: "Gaps between windows. Off packs them edge to edge.", cmd: ["omarchy-hyprland-window-gaps-toggle"] } ] },
    { name: "BODY", perks: [
      { id: "nightlight", name: "NIGHT SHIFT", glyph: "󰖔", desc: "Warm the screen for late-night runs.", cmd: ["omarchy", "toggle", "nightlight"] },
      { id: "awake", name: "STIM: STAY AWAKE", glyph: "󰅶", desc: "Never idle-lock or sleep while it runs.", cmd: ["omarchy-toggle-idle", "toggle"] } ] }
  ]
  readonly property var jackOut: [
    { name: "LOCK", glyph: "󰌾", cmd: ["omarchy", "system", "lock"] },
    { name: "SUSPEND", glyph: "󰒲", cmd: ["systemctl", "suspend"] },
    { name: "LOG OUT", glyph: "󰍃", cmd: ["omarchy", "system", "logout"] },
    { name: "REBOOT", glyph: "󰜉", cmd: ["omarchy", "system", "reboot"] },
    { name: "FLATLINE", glyph: "󰐥", cmd: ["omarchy", "system", "shutdown"] }
  ]

  // Selection: row 1-2 are perk tiers inside a branch column, row 3 is jack out.
  property int branch: 0
  property int row: 1
  property int sel: 0
  property int armed: -1

  readonly property var currentPerk: row < 3 ? branches[branch].perks[row - 1] : null

  function move(dx, dy) {
    armed = -1
    if (row === 3) {
      if (dy < 0) { row = 2; return }
      sel = Math.max(0, Math.min(jackOut.length - 1, sel + dx))
      return
    }
    if (dx !== 0) branch = Math.max(0, Math.min(branches.length - 1, branch + dx))
    if (dy !== 0) {
      var next = row + dy
      if (next >= 3) { row = 3; sel = Math.min(sel, jackOut.length - 1); return }
      row = Math.max(1, next)
    }
  }
  function activate(alt) {
    if (row === 3) {
      if (armed !== sel) { armed = sel; deck.sfx("click"); return }
      var cmd = jackOut[sel].cmd
      armed = -1
      deck.dismiss(function() { deck.run(cmd) })
      return
    }
    var p = currentPerk
    if (!p) return
    deck.run(p.cmd)
    deck.sfx("click")
    deck.refreshPerks()
  }

  // Attributes.
  Row {
    id: attrRow
    width: parent.width
    spacing: 18
    Repeater {
      model: c.attributes
      Item {
        required property var modelData
        width: (attrRow.width - 4 * 18) / 5
        height: 150
        Chamfer { anchors.fill: parent; cut: 16; fill: Qt.rgba(0.06, 0.05, 0.07, 0.85); stroke: pal.redFaint }
        Label {
          x: 24; y: 14
          text: modelData.level < 10 ? "0" + modelData.level : modelData.level
          color: pal.red
          font.weight: Font.Bold
          font.pixelSize: 64
        }
        Column {
          x: 24
          anchors.bottom: parent.bottom
          anchors.bottomMargin: 18
          width: parent.width - 48
          spacing: 2
          Label { text: modelData.name; font.weight: Font.Bold; font.pixelSize: 20; font.letterSpacing: 3 }
          Caption { width: parent.width; elide: Text.ElideRight; text: modelData.detail }
        }
        // Level pips.
        Column {
          anchors.right: parent.right
          anchors.rightMargin: 20
          y: 22
          spacing: 3
          Repeater {
            model: 10
            Rectangle {
              required property int index
              width: 14; height: 4
              color: (10 - index) * 2 <= modelData.level ? pal.red : pal.redDeep
            }
          }
        }
      }
    }
  }

  // Perk tree.
  Item {
    id: tree
    y: attrRow.height + 34
    width: parent.width - info.width - 36
    height: parent.height - y - jack.height - 30

    readonly property real colW: width / c.branches.length
    readonly property real node: 84
    readonly property real rootY: 22
    readonly property real busY: 76
    readonly property var tierY: [0, 150, 300]

    Caption { y: 0; text: "PERK TREE  //  NET.OS"; color: pal.red; font.pixelSize: 12 }

    // Wiring: a bus across the top and a lit drop down each branch whose first perk is active.
    Rectangle { x: tree.colW / 2; y: tree.busY; width: tree.width - tree.colW; height: 1; color: Qt.rgba(1, 0.38, 0.345, 0.35) }
    Repeater {
      model: c.branches
      Rectangle {
        required property var modelData
        required property int index
        readonly property bool lit: c.on[modelData.perks[0].id] === true
        x: tree.colW * index + tree.colW / 2 - width / 2
        y: tree.busY
        width: lit ? 2 : 1
        height: tree.tierY[2] - tree.busY
        color: lit ? pal.red : Qt.rgba(1, 0.38, 0.345, 0.35)
      }
    }

    Repeater {
      model: c.branches
      Item {
        id: col
        required property var modelData
        required property int index
        x: tree.colW * index
        width: tree.colW
        height: tree.height

        Label {
          anchors.horizontalCenter: parent.horizontalCenter
          y: tree.busY - 46
          text: col.modelData.name
          color: c.branch === col.index && c.row < 3 ? pal.red : pal.redDim
          font.weight: Font.Bold
          font.pixelSize: 17
          font.letterSpacing: 5
        }

        Repeater {
          model: col.modelData.perks
          Item {
            id: perk
            required property var modelData
            required property int index
            readonly property bool active: c.on[modelData.id] === true
            readonly property bool selected: c.row === index + 1 && c.branch === col.index
            x: (col.width - width) / 2
            y: tree.tierY[index + 1] - tree.node / 2
            width: tree.node
            height: tree.node + 40

            // Node: a rotated square, as the game draws its perks.
            Item {
              width: tree.node; height: tree.node
              Rectangle {
                anchors.centerIn: parent
                width: tree.node * 0.68; height: width
                rotation: 45
                antialiasing: true
                color: perk.active ? pal.red : Qt.rgba(0.05, 0.04, 0.06, 1)
                border.width: perk.selected ? 2 : 1
                border.color: perk.selected ? pal.cyan : (perk.active ? pal.red : Qt.rgba(1, 0.38, 0.345, 0.45))
                Behavior on color { ColorAnimation { duration: Style.duration(180) } }
              }
              Rectangle {
                visible: perk.active
                anchors.centerIn: parent
                width: tree.node * 0.9; height: width
                rotation: 45
                antialiasing: true
                color: "transparent"
                border.color: Qt.rgba(1, 0.38, 0.345, 0.3)
              }
              Text {
                anchors.centerIn: parent
                textFormat: Text.PlainText
                renderType: Text.NativeRendering
                text: perk.modelData.glyph
                color: perk.active ? pal.ink : pal.red
                font.family: "monospace"
                font.pixelSize: 22
              }
            }
            Caption {
              anchors.horizontalCenter: parent.horizontalCenter
              y: tree.node + 6
              text: perk.modelData.name
              color: perk.selected ? pal.cyan : (perk.active ? pal.red : pal.redDim)
              font.pixelSize: 11
            }
            MouseArea {
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              onClicked: { c.branch = col.index; c.row = perk.index + 1; c.activate(false) }
            }
          }
        }
      }
    }
  }

  // Selected perk card.
  Surface {
    id: info
    anchors.right: parent.right
    y: tree.y
    width: 420
    height: infoBody.implicitHeight + 52
    accent: c.currentPerk && c.on[c.currentPerk.id] ? pal.red : pal.redDim
    Column {
      id: infoBody
      x: 26; y: 24
      width: parent.width - 52
      spacing: 10
      Caption { text: c.currentPerk ? c.branches[c.branch].name + " PERK" : "JACK OUT"; color: pal.red }
      Label { width: parent.width; text: c.currentPerk ? c.currentPerk.name : c.jackOut[c.sel].name; font.weight: Font.Bold; font.pixelSize: 28 }
      Row {
        spacing: 8
        Rectangle { width: 8; height: 8; rotation: 45; antialiasing: true; anchors.verticalCenter: parent.verticalCenter
          color: c.currentPerk && c.on[c.currentPerk.id] ? pal.red : pal.redDim }
        Caption {
          text: c.currentPerk ? (c.on[c.currentPerk.id] ? "UNLOCKED  //  ACTIVE" : "LOCKED  //  INACTIVE") : (c.armed === c.sel ? "ARMED  //  PRESS ↵ AGAIN" : "PRESS ↵ TO ARM")
          color: c.currentPerk ? (c.on[c.currentPerk.id] ? pal.red : pal.redDim) : (c.armed === c.sel ? pal.yellow : pal.redDim)
        }
      }
      Rectangle { width: parent.width; height: 1; color: pal.redLine }
      Label {
        width: parent.width
        wrapMode: Text.Wrap
        text: c.currentPerk ? c.currentPerk.desc : "End the session. The city will still be here."
        color: pal.textDim
        font.pixelSize: 16
      }
    }
  }

  // Jack out.
  Row {
    id: jack
    anchors.bottom: parent.bottom
    spacing: 14
    height: 52
    Label { text: "JACK OUT"; color: c.row === 3 ? pal.red : pal.redDim; font.weight: Font.Bold; font.pixelSize: 17; font.letterSpacing: 5; anchors.verticalCenter: parent.verticalCenter }
    Item { width: 10; height: 1 }
    Repeater {
      model: c.jackOut
      Item {
        id: jo
        required property var modelData
        required property int index
        readonly property bool selected: c.row === 3 && c.sel === index
        readonly property bool armedHere: c.armed === index
        width: 170; height: 48
        Chamfer {
          anchors.fill: parent
          cut: 10
          fill: jo.armedHere ? Qt.rgba(1, 0.27, 0.33, 0.25) : (jo.selected ? Qt.rgba(1, 0.38, 0.345, 0.1) : "transparent")
          stroke: jo.armedHere ? pal.hot : (jo.selected ? pal.cyan : pal.redFaint)
        }
        Row {
          anchors.centerIn: parent
          spacing: 10
          Text { textFormat: Text.PlainText; renderType: Text.NativeRendering; text: jo.modelData.glyph; color: jo.armedHere ? pal.hot : pal.red; font.family: "monospace"; font.pixelSize: 18; anchors.verticalCenter: parent.verticalCenter }
          Label { text: jo.armedHere ? "CONFIRM" : jo.modelData.name; color: jo.armedHere ? pal.hot : pal.text; font.weight: Font.Bold; font.pixelSize: 15; font.letterSpacing: 2; anchors.verticalCenter: parent.verticalCenter }
        }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { c.row = 3; c.sel = jo.index; c.activate(false) } }
      }
    }
  }
}

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import "../nightcity-kit"
import "Calculator.js" as Calculator
import "Converter.js" as Converter
import "Programmer.js" as Programmer

// NC//DECK: one panel for everything, laid out like the game's hub menu.
// Tabs: INVENTORY (apps), JOURNAL (gigs, messages), MAP (workspaces, windows),
// CHARACTER (stats, perk tree of toggles), CRAFTING (maths), STASH (clipboard),
// RADIO (now playing, Spotify requests), DATABASE (files, web, commands), HELP (every shortcut, fuzzy search).
// Payload: {"tab": "map"} opens on a tab.
Item {
  id: root

  property var shell: null
  property var manifest: null

  Pal { id: pal }

  readonly property var tabs: [
    { id: "inventory", label: "INVENTORY" },
    { id: "journal", label: "JOURNAL" },
    { id: "map", label: "MAP" },
    { id: "character", label: "CHARACTER" },
    { id: "crafting", label: "CRAFTING" },
    { id: "stash", label: "STASH" },
    { id: "radio", label: "RADIO" },
    { id: "database", label: "DATABASE" },
    { id: "help", label: "HELP" }
  ]
  function tabIndex(id) { return tabs.findIndex(function(t) { return t.id === id }) }

  property bool opened: false
  property bool shown: false
  property int tab: 0
  property string query: ""
  property bool autoCraft: false
  property var pendingAction: null
  property var targetScreen: null

  readonly property string home: Quickshell.env("HOME")
  readonly property string here: Qt.resolvedUrl(".").toString().replace("file://", "")
  readonly property string themeBin: home + "/.config/omarchy/themes/night-city/bin/"

  // Query without its routing prefix.
  readonly property string term: /^[=@+\/"?~]/.test(query) ? query.substring(1).trim() : query.trim()

  // ----------------------------------------------------------------- data
  property var stats: ({})
  property var perks: ({})
  property var usage: ({})
  property var gigs: []
  property var messages: []
  property var clients: []
  property int activeWs: 1

  function craft(text) {
    var t = String(text || "").trim()
    if (t === "") return null
    var v = Calculator.evaluate(t)
    if (v !== null) return { kind: "CALCULATION", input: t, output: v.toLocaleString(Qt.locale("en_US"), "f", 10).replace(/\.?0+$/, ""), value: String(v), extra: [] }
    var p = Programmer.evaluate(t)
    if (p) return { kind: "BASE CONVERSION", input: t, output: p.results[0].text, value: String(p.results[0].value), extra: p.results.slice(1).map(function(r) { return [r.label, r.text] }) }
    var c = Converter.convert(t)
    if (c) return { kind: "UNIT CONVERSION", input: c.expression, output: c.text, value: String(c.value), extra: [] }
    return null
  }

  function open(payloadJson) {
    var p = {}
    try { p = JSON.parse(payloadJson || "{}") } catch (e) {}
    var monitor = Hyprland.focusedMonitor
    targetScreen = Quickshell.screens.find(function(s) { return monitor && s.name === monitor.name }) || Quickshell.screens[0]
    setQuery("")
    autoCraft = false
    var wanted = tabs.findIndex(function(t) { return t.id === p.tab })
    if (wanted >= 0) tab = wanted
    refresh()
    opened = true
    shown = true
    Qt.callLater(function() { input.forceActiveFocus() })
  }

  function close() {
    shown = false
    closeTimer.restart()
  }

  function dismiss(action) {
    pendingAction = action || null
    if (shell && typeof shell.hide === "function") shell.hide("nightcity.deck")
    else close()
  }

  Timer {
    id: closeTimer
    interval: Style.duration(140)
    onTriggered: {
      root.opened = false
      var action = root.pendingAction
      root.pendingAction = null
      if (action) Qt.callLater(action)
    }
  }

  function run(argv) { Quickshell.execDetached(argv) }
  // The search field owns the text; everything else writes through it.
  function setQuery(text) { input.text = text; input.cursorPosition = input.text.length }
  function copy(text) {
    run(["sh", "-c", "printf %s \"$1\" | wl-copy", "_", String(text)])
    run(["notify-send", "-a", "Night City", "-t", "1400", "COPIED TO CLIPBOARD", String(text).substring(0, 120)])
  }
  function sfx(name) { run(["omarchy-shell", "-q", "nightcity.sfx", "play", name]) }

  function refresh() {
    statsProc.running = true
    perksProc.running = true
    gigsProc.running = true
    clientsProc.running = true
    usageFile.reload()
    historyFile.reload()
  }
  function refreshPerks() { perkDelay.restart() }
  Timer { id: perkDelay; interval: 700; onTriggered: perksProc.running = true }

  function recordUse(id) {
    var next = {}
    for (var k in usage) next[k] = usage[k]
    next[id] = (next[id] || 0) + 1
    usage = next
    usageFile.setText(JSON.stringify(next))
  }

  Process {
    id: statsProc
    command: [root.here + "stats.sh"]
    stdout: StdioCollector {
      onStreamFinished: {
        var out = {}
        text.split("\n").forEach(function(line) {
          var at = line.indexOf(" ")
          if (at > 0) out[line.substring(0, at)] = line.substring(at + 1)
        })
        root.stats = out
      }
    }
  }
  Process {
    id: perksProc
    command: [root.here + "perks.sh"]
    stdout: StdioCollector {
      onStreamFinished: {
        var out = {}
        text.split("\n").forEach(function(line) {
          var f = line.trim().split(" ")
          if (f.length === 2) out[f[0]] = f[1] === "on"
        })
        root.perks = out
      }
    }
  }
  Process {
    id: gigsProc
    command: ["omarchy-reminder", "show", "--json"]
    stdout: StdioCollector {
      onStreamFinished: { try { root.gigs = JSON.parse(text).reminders || [] } catch (e) { root.gigs = [] } }
    }
  }
  Process {
    id: clientsProc
    command: ["sh", "-c", "hyprctl -j clients; echo; hyprctl -j activeworkspace"]
    stdout: StdioCollector {
      onStreamFinished: {
        var parts = text.split(/\n(?=\{)/)
        try { root.clients = JSON.parse(parts[0]).filter(function(c) { return c.mapped && c.workspace && c.workspace.id > 0 }) } catch (e) { root.clients = [] }
        try { root.activeWs = JSON.parse(parts[1]).id } catch (e) {}
      }
    }
  }
  FileView {
    id: usageFile
    path: root.home + "/.local/state/omarchy/night-city-deck.json"
    printErrors: false
    onLoaded: { try { root.usage = JSON.parse(text()) || {} } catch (e) { root.usage = {} } }
    onLoadFailed: root.usage = {}
  }
  FileView {
    id: historyFile
    path: root.home + "/.local/state/omarchy/notifications/history.json"
    printErrors: false
    onLoaded: {
      try {
        var rows = JSON.parse(text())
        rows.sort(function(a, b) { return (b.ts || 0) - (a.ts || 0) })
        root.messages = rows.slice(0, 60)
      } catch (e) { root.messages = [] }
    }
  }

  // Routing: a prefix picks the tab; plain sums jump to crafting and back.
  onQueryChanged: {
    var c = query.charAt(0)
    if (c === "=") tab = tabIndex("crafting")
    else if (c === "@") tab = tabIndex("map")
    else if (c === "/" || c === "!" || c === ">") tab = tabIndex("database")
    else if (c === "+") tab = tabIndex("journal")
    else if (c === "\"") tab = tabIndex("stash")
    else if (c === "?") tab = tabIndex("help")
    else if (c === "~") tab = tabIndex("radio")
    else if (tab === 0 && craft(query) !== null) { autoCraft = true; tab = tabIndex("crafting") }
    else if (autoCraft && query === "") { autoCraft = false; tab = 0 }
  }

  function switchTab(delta) {
    autoCraft = false
    tab = (tab + delta + tabs.length) % tabs.length
    sfx("blip")
  }

  readonly property var pages: [inventory, journal, cityMap, character, crafting, stash, radio, database, help]
  readonly property var page: pages[tab]

  // ------------------------------------------------------------------ view
  PanelWindow {
    id: panel
    visible: root.opened
    screen: root.targetScreen
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "nightcity-deck"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    Item {
      id: stage
      anchors.fill: parent
      opacity: root.shown ? 1 : 0
      Behavior on opacity { NumberAnimation { duration: Style.duration(root.shown ? 180 : 130); easing.type: Easing.OutCubic } }

      // Backdrop: deep scrim, a red bloom from below, a dot grid, scanlines.
      Rectangle { anchors.fill: parent; color: Qt.rgba(0.02, 0.016, 0.027, 0.96) }
      Rectangle {
        anchors.fill: parent
        gradient: Gradient {
          GradientStop { position: 0.0; color: "transparent" }
          GradientStop { position: 0.75; color: "transparent" }
          GradientStop { position: 1.0; color: Qt.rgba(1, 0.24, 0.24, 0.10) }
        }
      }
      Image {
        anchors.fill: parent
        source: Qt.resolvedUrl("grid.png")
        fillMode: Image.Tile
        opacity: 0.5
      }
      MouseArea { anchors.fill: parent; onClicked: root.dismiss() }

      Item {
        id: content
        width: Math.min(parent.width - 200, 2560)
        anchors.horizontalCenter: parent.horizontalCenter
        y: 56
        height: parent.height - 56 - 40
        transform: Translate { y: root.shown ? 0 : 14; Behavior on y { NumberAnimation { duration: Style.duration(200); easing.type: Easing.OutCubic } } }
        MouseArea { anchors.fill: parent }

        // Header.
        Item {
          id: header
          width: parent.width
          height: 64

          Row {
            spacing: 16
            anchors.verticalCenter: parent.verticalCenter
            Item {
              width: 72; height: 30
              anchors.verticalCenter: parent.verticalCenter
              Chamfer { anchors.fill: parent; cut: 8; cutTL: false; cutTR: true; cutBR: false; cutBL: true; fill: pal.yellow }
              Label { anchors.centerIn: parent; text: "NC//"; color: pal.ink; font.weight: Font.Bold; font.pixelSize: 21 }
            }
            Column {
              anchors.verticalCenter: parent.verticalCenter
              spacing: -2
              Label { text: "DECK"; color: pal.red; font.weight: Font.Bold; font.pixelSize: 26; font.letterSpacing: 4 }
              Caption { text: "NETRUNNER INTERFACE  //  NET.OS 2077"; font.pixelSize: 10 }
            }
          }

          // Tabs, with the cycle keys at either end as in the game.
          Row {
            anchors.centerIn: parent
            spacing: 6
            KeyHint { key: "⇧TAB"; anchors.verticalCenter: parent.verticalCenter }
            Item { width: 14; height: 1 }
            Repeater {
              model: root.tabs
              Item {
                id: tabItem
                required property var modelData
                required property int index
                readonly property bool active: index === root.tab
                width: tabLabel.implicitWidth + 26
                height: 44
                Label {
                  id: tabLabel
                  anchors.centerIn: parent
                  text: tabItem.modelData.label
                  color: tabItem.active ? pal.red : (tabMouse.containsMouse ? pal.red : pal.redDim)
                  font.weight: Font.Bold
                  font.pixelSize: 17
                  font.letterSpacing: 3
                  Behavior on color { ColorAnimation { duration: Style.duration(140) } }
                }
                Rectangle {
                  anchors.horizontalCenter: parent.horizontalCenter
                  anchors.bottom: parent.bottom
                  width: tabItem.active ? parent.width - 16 : 0
                  height: 2
                  color: pal.red
                  Behavior on width { NumberAnimation { duration: Style.duration(200); easing.type: Easing.OutCubic } }
                }
                Rectangle {
                  visible: tabItem.active
                  anchors.horizontalCenter: parent.horizontalCenter
                  anchors.bottom: parent.bottom
                  width: parent.width - 16
                  height: 14
                  gradient: Gradient {
                    GradientStop { position: 0; color: "transparent" }
                    GradientStop { position: 1; color: Qt.rgba(1, 0.38, 0.345, 0.18) }
                  }
                }
                MouseArea {
                  id: tabMouse
                  anchors.fill: parent
                  hoverEnabled: true
                  cursorShape: Qt.PointingHandCursor
                  onClicked: { root.autoCraft = false; root.tab = tabItem.index; input.forceActiveFocus() }
                }
              }
            }
            Item { width: 14; height: 1 }
            KeyHint { key: "TAB"; anchors.verticalCenter: parent.verticalCenter }
          }

          // Character readout, top right, as the game shows level and money.
          Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 26
            Repeater {
              model: [
                ["LEVEL", String(Math.floor(Number(root.stats.up || 0) / 86400) + 1)],
                ["STREET CRED", String(root.stats.pkgs || "--")],
                ["€$", Number((root.stats.free || 0) * 1000).toLocaleString(Qt.locale("en_US"), "f", 0)]
              ]
              Column {
                required property var modelData
                spacing: -2
                Caption { text: modelData[0]; font.pixelSize: 10; anchors.right: parent.right }
                Label { text: modelData[1]; color: modelData[0] === "€$" ? pal.yellow : pal.text; font.weight: Font.Bold; font.pixelSize: 20; anchors.right: parent.right }
              }
            }
          }
        }

        Rectangle { id: headerRule; y: header.height + 6; width: parent.width; height: 1; color: pal.redLine }

        // Search line.
        Item {
          id: searchRow
          y: headerRule.y + 18
          width: parent.width
          height: 44
          Label {
            id: prompt
            anchors.verticalCenter: parent.verticalCenter
            text: ">_"
            color: pal.cyan
            font.weight: Font.Bold
            font.pixelSize: 22
          }
          TextInput {
            id: input
            anchors.left: prompt.right
            anchors.leftMargin: 14
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            color: pal.text
            selectionColor: Qt.rgba(1, 0.38, 0.345, 0.4)
            font.family: pal.display
            font.pixelSize: 24
            font.letterSpacing: 1
            renderType: Text.NativeRendering
            onTextChanged: root.query = text
            cursorDelegate: Rectangle {
              width: 10
              color: pal.cyan
              opacity: 0.85
              SequentialAnimation on opacity { loops: Animation.Infinite; NumberAnimation { to: 0.15; duration: 520 } NumberAnimation { to: 0.85; duration: 520 } }
            }

            Keys.onPressed: function(event) {
              var ctrl = event.modifiers & Qt.ControlModifier
              var shift = event.modifiers & Qt.ShiftModifier
              if (event.key === Qt.Key_Escape) {
                if (input.text !== "") input.text = ""
                else root.dismiss()
              } else if (event.key === Qt.Key_Tab) root.switchTab(1)
              else if (event.key === Qt.Key_Backtab) root.switchTab(-1)
              else if (ctrl && event.key >= Qt.Key_1 && event.key <= Qt.Key_9) { root.autoCraft = false; root.tab = event.key - Qt.Key_1 }
              else if (event.key === Qt.Key_Up) root.page.move(0, -1)
              else if (event.key === Qt.Key_Down) root.page.move(0, 1)
              else if (ctrl && root.page.seek && (event.key === Qt.Key_Left || event.key === Qt.Key_Right)) root.page.seek(event.key === Qt.Key_Left ? -10 : 10)
              else if (event.key === Qt.Key_Left && (root.page.wantsHorizontal || ctrl)) root.page.move(-1, 0)
              else if (event.key === Qt.Key_Right && (root.page.wantsHorizontal || ctrl)) root.page.move(1, 0)
              else if (shift && root.page.queue && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)) root.page.queue()
              else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) root.page.activate(ctrl)
              else if (ctrl && event.key === Qt.Key_L && root.page.toggleLyrics) root.page.toggleLyrics()
              else if (ctrl && event.key === Qt.Key_Q && root.page.toggleQueue) root.page.toggleQueue()
              else return
              event.accepted = true
            }
          }
          Label {
            visible: root.query === ""
            anchors.left: input.left
            anchors.verticalCenter: parent.verticalCenter
            text: root.page.placeholder
            color: pal.redDim
            font.pixelSize: 24
            font.letterSpacing: 1
          }
          Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: pal.redFaint }
        }

        // Pages.
        Item {
          id: pageArea
          y: searchRow.y + searchRow.height + 28
          width: parent.width
          height: footer.y - y - 24

          Inventory { id: inventory; deck: root; anchors.fill: parent; visible: root.tab === 0 }
          Journal { id: journal; deck: root; anchors.fill: parent; visible: root.tab === 1 }
          CityMap { id: cityMap; deck: root; anchors.fill: parent; visible: root.tab === 2 }
          Character { id: character; deck: root; anchors.fill: parent; visible: root.tab === 3 }
          Crafting { id: crafting; deck: root; anchors.fill: parent; visible: root.tab === 4 }
          Stash { id: stash; deck: root; anchors.fill: parent; visible: root.tab === 5 }
          Radio { id: radio; deck: root; anchors.fill: parent; visible: root.tab === 6 }
          Database { id: database; deck: root; anchors.fill: parent; visible: root.tab === 7 }
          Help { id: help; deck: root; anchors.fill: parent; visible: root.tab === 8 }
        }

        // Key hints along the bottom, as on every game menu.
        Item {
          id: footer
          y: parent.height - height
          width: parent.width
          height: 34
          Rectangle { width: parent.width; height: 1; color: pal.redLine }
          Row {
            y: 12
            spacing: 26
            Repeater {
              model: root.page.hints
              Row {
                required property var modelData
                spacing: 8
                KeyHint { key: modelData[0] }
                Caption { text: modelData[1]; anchors.verticalCenter: parent.verticalCenter; color: pal.red }
              }
            }
          }
          Row {
            anchors.right: parent.right
            y: 12
            spacing: 26
            Repeater {
              model: [["?", "HELP"], ["ESC", "BACK"], ["CTRL 1-9", "JUMP TO TAB"]]
              Row {
                required property var modelData
                spacing: 8
                KeyHint { key: modelData[0] }
                Caption { text: modelData[1]; anchors.verticalCenter: parent.verticalCenter }
              }
            }
          }
        }
      }
    }
  }
}

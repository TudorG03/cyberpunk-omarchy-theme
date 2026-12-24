import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import "../nightcity-kit"
import "Explain.js" as Explain

// DATABASE: files under home (recent ones when empty), web searches with
// !g !yt !gh !w !aw !r, "!q question" for a language model, and "> command" to run something in a terminal, with every
// flag explained from its manual as you type.
Item {
  id: db
  property var deck: null
  Pal { id: pal }

  readonly property bool wantsHorizontal: false
  readonly property string placeholder: "SEARCH SHARDS  //  !G WEB   !YT VIDEO   !GH CODE   !AW ARCH WIKI   !Q ASK AI   > RUN COMMAND"
  readonly property var hints: mode === "run" ? [["↵", "BREACH  //  RUN IN TERMINAL"], ["↑ ↓", "SCROLL FLAGS"]]
    : mode === "ask" ? oracle.hints
    : mode === "web" ? [["↵", "OPEN IN BROWSER"]]
    : [["↵", "OPEN SHARD"], ["CTRL ↵", "OPEN FOLDER"], ["↑ ↓", "SELECT"]]

  readonly property var engines: ({
    g: ["GOOGLE", "https://www.google.com/search?q="],
    yt: ["YOUTUBE", "https://www.youtube.com/results?search_query="],
    gh: ["GITHUB", "https://github.com/search?type=repositories&q="],
    w: ["WIKIPEDIA", "https://en.wikipedia.org/w/index.php?search="],
    aw: ["ARCH WIKI", "https://wiki.archlinux.org/index.php?search="],
    r: ["REDDIT", "https://www.reddit.com/search/?q="]
  })

  readonly property string raw: deck ? deck.query.trim() : ""
  readonly property string mode: raw.charAt(0) === ">" ? "run" : (/^!q(\s|$)/i.test(raw) ? "ask" : (raw.charAt(0) === "!" ? "web" : "files"))
  readonly property var web: {
    var m = raw.match(/^!(\w+)\s*(.*)$/)
    if (!m) return null
    var e = engines[m[1].toLowerCase()] || engines.g
    var q = engines[m[1].toLowerCase()] ? m[2] : (m[1] + " " + m[2]).trim()
    return { name: e[0], url: e[1] + encodeURIComponent(q), q: q }
  }
  readonly property string command: mode === "run" ? raw.substring(1).trim() : ""
  readonly property string needle: mode === "files" ? (deck ? deck.term : "") : ""

  property var files: []
  property int sel: 0
  readonly property var current: files[sel] || null

  function kind(path) {
    if (path.slice(-1) === "/") return "DIRECTORY"
    var ext = (path.match(/\.([a-z0-9]+)$/i) || ["", ""])[1].toLowerCase()
    if (/^(png|jpe?g|webp|gif|svg|bmp)$/.test(ext)) return "IMAGE"
    if (/^(mp4|mkv|webm|mov|avi)$/.test(ext)) return "VIDEO"
    if (/^(mp3|flac|ogg|wav|m4a)$/.test(ext)) return "AUDIO"
    if (/^(pdf|epub|docx?|odt|md|txt)$/.test(ext)) return "DOCUMENT"
    if (/^(qml|js|ts|py|rs|go|c|cpp|h|sh|lua|java|kt|json|toml|ya?ml)$/.test(ext)) return "CODE"
    if (/^(zip|tar|gz|xz|zst|7z)$/.test(ext)) return "ARCHIVE"
    return ext ? ext.toUpperCase() : "DATA"
  }
  function size(bytes) {
    var b = Number(bytes)
    if (b > 1073741824) return (b / 1073741824).toFixed(1) + " GB"
    if (b > 1048576) return (b / 1048576).toFixed(1) + " MB"
    if (b > 1024) return (b / 1024).toFixed(0) + " KB"
    return b + " B"
  }
  function shortPath(p) { return deck ? p.replace(deck.home, "~") : p }

  function parse(text) {
    files = String(text || "").split("\n").filter(function(l) { return l.indexOf("\t") > 0 }).map(function(l) {
      var t = l.indexOf("\t")
      var path = l.substring(t + 1)
      var clean = path.replace(/\/$/, "")
      return { path: path, size: l.substring(0, t), name: clean.substring(clean.lastIndexOf("/") + 1) }
    })
    sel = 0
  }

  Process { id: finder; stdout: StdioCollector { onStreamFinished: db.parse(text) } }
  Timer {
    id: debounce
    interval: 180
    onTriggered: {
      if (finder.running) finder.running = false
      var dir = db.deck.here
      finder.command = db.needle.length >= 2 ? [dir + "files.sh", db.needle] : [dir + "recent.sh"]
      finder.running = true
    }
  }
  onNeedleChanged: if (mode === "files" && deck && deck.opened) debounce.restart()
  Connections {
    target: db.deck
    function onOpenedChanged() { if (db.deck.opened) debounce.restart() }
  }

  // Manuals read so far, by name; null means there is none.
  property var manuals: ({})
  property var explained: []
  function explain() {
    var need = Explain.missing(command, manuals)
    if (need.length === 0) { explained = Explain.rows(command, manuals); return }
    if (reader.running) return
    reader.command = [deck.here + "explain.sh"].concat(need)
    reader.running = true
  }
  onCommandChanged: if (command === "") explained = []; else explainDelay.restart()
  Timer { id: explainDelay; interval: 120; onTriggered: db.explain() }
  Process {
    id: reader
    stdout: StdioCollector {
      onStreamFinished: {
        var next = Object.assign({}, db.manuals, Explain.records(text))
        // Whatever the reader could not answer counts as having no manual, so it isn't asked again.
        reader.command.slice(1).forEach(function(n) { if (next[n] === undefined) next[n] = null })
        db.manuals = next
        explainDelay.restart()
      }
    }
  }

  function move(dx, dy) {
    if (mode === "run") {
      flags.contentY = Math.max(0, Math.min(Math.max(0, flags.contentHeight - flags.height), flags.contentY + dy * 120))
      return
    }
    if (mode === "ask") { if (dx) oracle.step(dx); else oracle.scroll(dy); return }
    if (mode !== "files") return
    sel = Math.max(0, Math.min(files.length - 1, sel + dy))
    list.positionViewAtIndex(sel, ListView.Contain)
  }
  function activate(alt) {
    if (mode === "run") {
      if (command === "") return
      var cmd = command
      deck.dismiss(function() { deck.run(["xdg-terminal-exec", "bash", "-c", cmd + "; echo; read -n 1 -s -r -p '[ PRESS ANY KEY TO JACK OUT ]'"]) })
    } else if (mode === "ask") {
      oracle.activate()
    } else if (mode === "web") {
      if (!web || web.q === "") return
      var url = web.url
      deck.dismiss(function() { deck.run(["xdg-open", url]) })
    } else if (current) {
      var target = alt ? current.path.replace(/\/?[^\/]+\/?$/, "") : current.path
      deck.dismiss(function() { deck.run(["xdg-open", target]) })
    }
  }

  // Command / web card.
  Surface {
    id: commandCard
    visible: db.mode === "run" || db.mode === "web"
    width: parent.width * 0.6
    height: db.mode === "run" ? 160 : 220
    accent: db.mode === "run" ? pal.yellow : pal.cyan
    Column {
      x: 32; y: 28
      width: parent.width - 64
      spacing: 12
      Caption { text: db.mode === "run" ? "ICEBREAKER  //  QUICKHACK UPLOAD" : "NET SEARCH  //  " + (db.web ? db.web.name : ""); color: db.mode === "run" ? pal.yellow : pal.cyan }
      Label {
        width: parent.width
        text: db.mode === "run" ? (db.command || "TYPE A COMMAND") : (db.web && db.web.q ? db.web.q : "TYPE WHAT TO SEARCH FOR")
        font.family: db.mode === "run" ? "monospace" : pal.display
        font.pixelSize: 30
      }
      Rectangle { width: parent.width; height: 1; color: pal.redLine }
      Caption { text: db.mode === "run" ? "RUNS IN A NEW TERMINAL  //  OUTPUT STAYS UNTIL YOU PRESS A KEY" : "OPENS IN YOUR BROWSER" }
    }
  }

  Ask {
    id: oracle
    anchors.fill: parent
    deck: db.deck
    active: db.mode === "ask"
    visible: active
    question: active ? db.raw.substring(2).trim() : ""
  }

  // What the command and each flag mean.
  ListView {
    id: flags
    visible: db.mode === "run"
    y: commandCard.height + 28
    width: parent.width
    height: parent.height - y
    clip: true
    spacing: 4
    model: db.explained
    delegate: Item {
      id: row
      required property var modelData
      required property int index
      readonly property bool isCommand: modelData.type === "command"
      width: flags.width
      height: isCommand ? (index === 0 ? 44 : 64) : Math.max(46, Math.max(meaning.implicitHeight, names.implicitHeight) + 24)

      Row {
        visible: row.isCommand
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 12
        spacing: 16
        Label { id: commandName; text: row.isCommand ? row.modelData.name : ""; color: pal.yellow; font.family: "monospace"; font.weight: Font.Bold; font.pixelSize: 20 }
        Label {
          anchors.baseline: commandName.baseline
          width: Math.min(implicitWidth, flags.width - commandName.width - 16)
          text: !row.isCommand ? "" : (row.modelData.known ? row.modelData.summary : "No manual found for this command")
          color: row.modelData.known ? pal.text : pal.redDim
          font.pixelSize: 17
        }
      }

      Item {
        visible: !row.isCommand
        anchors.fill: parent
        Rectangle { anchors.fill: parent; color: row.modelData.type === "flag" ? Qt.rgba(1, 0.38, 0.345, 0.1) : "transparent" }
        Rectangle { width: 2; height: parent.height; color: row.modelData.type !== "flag" ? pal.redFaint : (row.modelData.known ? pal.cyan : pal.redDim) }
        Column {
          id: names
          x: 18; y: 12
          width: flags.width * 0.3
          spacing: 4
          Label {
            visible: text !== ""
            width: parent.width
            text: row.isCommand ? "" : (row.modelData.flag + (row.modelData.value ? "  " + row.modelData.value : ""))
            color: row.modelData.known ? pal.cyan : pal.redDim
            font.family: "monospace"
            font.weight: Font.Bold
            font.pixelSize: 17
          }
          Label {
            visible: text !== "" && text !== row.modelData.flag
            width: parent.width
            text: row.isCommand ? "" : row.modelData.head
            color: row.modelData.type === "flag" ? pal.textDim : pal.text
            font.family: "monospace"
            font.pixelSize: 14
          }
        }
        Label {
          id: meaning
          x: names.x + names.width + 24; y: 12
          width: parent.width - x - 18
          text: row.isCommand ? "" : (row.modelData.known ? row.modelData.desc : "Not in this command's manual")
          color: row.modelData.known ? pal.text : pal.redDim
          wrapMode: Text.Wrap
          maximumLineCount: 3
          font.pixelSize: 16
        }
      }
    }
  }

  // Files.
  Item {
    visible: db.mode === "files"
    anchors.fill: parent

    Label { text: db.needle.length >= 2 ? "SHARDS FOUND" : "RECENT SHARDS"; color: pal.red; font.weight: Font.Bold; font.pixelSize: 22; font.letterSpacing: 4 }
    Caption { x: list.width - implicitWidth; y: 8; text: db.files.length + " ENTRIES" }
    Rectangle { y: 36; width: list.width; height: 1; color: pal.redLine }

    ListView {
      id: list
      y: 52
      width: parent.width - card.width - 40
      height: parent.height - y
      clip: true
      spacing: 4
      model: db.files
      delegate: Item {
        id: f
        required property var modelData
        required property int index
        readonly property bool selected: index === db.sel
        width: list.width
        height: 46
        Rectangle { anchors.fill: parent; color: f.selected ? Qt.rgba(1, 0.38, 0.345, 0.1) : "transparent" }
        Rectangle { width: 2; height: parent.height; color: f.selected ? pal.cyan : pal.redFaint }
        Caption { x: 18; width: 110; anchors.verticalCenter: parent.verticalCenter; text: db.kind(f.modelData.path); color: pal.red }
        Label { x: 140; width: parent.width * 0.32; anchors.verticalCenter: parent.verticalCenter; text: f.modelData.name; font.pixelSize: 16 }
        Label { x: 160 + parent.width * 0.32; width: parent.width - x - 120; anchors.verticalCenter: parent.verticalCenter; text: db.shortPath(f.modelData.path); color: pal.textDim; font.pixelSize: 14; elide: Text.ElideMiddle }
        Caption { anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter; text: db.size(f.modelData.size) }
        MouseArea { anchors.fill: parent; hoverEnabled: true; onEntered: db.sel = f.index; onClicked: db.activate(false) }
      }
    }

    Surface {
      id: card
      anchors.right: parent.right
      width: 420
      height: cardBody.implicitHeight + 52
      visible: db.current !== null
      Column {
        id: cardBody
        x: 26; y: 26
        width: parent.width - 52
        spacing: 10
        Caption { text: db.current ? "SHARD  //  " + db.kind(db.current.path) : ""; color: pal.red }
        Label { width: parent.width; wrapMode: Text.WrapAnywhere; maximumLineCount: 3; text: db.current ? db.current.name : ""; font.weight: Font.Bold; font.pixelSize: 24 }
        Image {
          visible: db.current && db.kind(db.current.path) === "IMAGE"
          width: parent.width
          height: visible ? 220 : 0
          fillMode: Image.PreserveAspectFit
          asynchronous: true
          sourceSize: Qt.size(800, 440)
          source: visible ? "file://" + db.current.path : ""
        }
        Rectangle { width: parent.width; height: 1; color: pal.redLine }
        Repeater {
          model: db.current ? [["SIZE", db.size(db.current.size)], ["LOCATION", db.shortPath(db.current.path.replace(/\/?[^\/]+\/?$/, ""))]] : []
          Item {
            required property var modelData
            width: cardBody.width
            height: 18
            Caption { text: modelData[0] }
            Caption { anchors.right: parent.right; width: parent.width * 0.7; horizontalAlignment: Text.AlignRight; elide: Text.ElideMiddle; text: modelData[1]; color: pal.text; font.capitalization: Font.MixedCase; font.letterSpacing: 0.4 }
          }
        }
      }
    }
  }
}

import QtQuick
import Quickshell.Io
import "../nightcity-kit"

// !q in the database: a question for a language model, answered in the deck.
// ask.sh talks to the models and moves on to the next one when one fails.
Item {
  id: ask
  property var deck: null
  property bool active: false
  property string question: ""
  Pal { id: pal }

  property var models: []
  property string chosen: ""
  // The question on screen, the model answering it, and what came back.
  property string asked: ""
  property string answering: ""
  property string answer: ""
  property var failures: []
  property string error: ""
  property bool finished: false
  readonly property bool busy: runner.running
  readonly property bool answered: finished && question === asked && error === ""
  readonly property var hints: [answered ? ["↵", "COPY ANSWER"] : ["↵", busy ? "WAITING FOR ANSWER" : "ASK"], ["CTRL ← →", "SWITCH MODEL"], ["↑ ↓", "SCROLL"]]

  function nameOf(id) {
    var m = models.find(function(m) { return m.id === id })
    return m ? m.name : id
  }

  // A pending answer is dropped when the deck closes or the question is cleared.
  function stop() {
    runner.running = false
    asked = answering = answer = error = ""
    failures = []
    finished = false
  }
  onActiveChanged: if (active) lister.running = true; else stop()
  Connections {
    target: ask.deck
    function onOpenedChanged() { if (!ask.deck.opened) ask.stop() }
  }

  function choose(id) {
    if (busy || id === chosen) return
    chosen = id
    choice.setText(id)
    // The same question can now go to the other model.
    asked = ""
  }
  function step(delta) {
    if (models.length === 0) return
    var at = models.findIndex(function(m) { return m.id === ask.chosen })
    choose(models[(at + delta + models.length) % models.length].id)
  }
  function scroll(delta) {
    view.contentY = Math.max(0, Math.min(Math.max(0, view.contentHeight - view.height), view.contentY + delta * 90))
  }
  function activate() {
    if (question === "" || busy || models.length === 0) return
    if (answered) { deck.copy(answer); return }
    stop()
    asked = question
    runner.command = [deck.here + "ask.sh", "ask", chosen]
    runner.running = true
  }

  function receive(line) {
    var r
    try { r = JSON.parse(line) } catch (e) { return }
    if (r.model) { answering = r.model; answer = ""; view.contentY = 0 }
    else if (r.text) answer += r.text
    else if (r.failed) { failures = failures.concat([nameOf(r.failed) + ": " + r.why]); answer = "" }
    else if (r.done) { answer = answer.trim(); finished = true }
    else if (r.error) { error = r.error; finished = true }
  }

  Process {
    id: runner
    stdinEnabled: true
    onStarted: { write(ask.asked); stdinEnabled = false }
    onExited: {
      stdinEnabled = true
      if (ask.asked !== "" && !ask.finished) { ask.error = "The answer was cut off."; ask.finished = true }
    }
    stdout: SplitParser { onRead: function(line) { ask.receive(line) } }
  }
  Process {
    id: lister
    command: ask.deck ? [ask.deck.here + "ask.sh", "models"] : []
    stdout: StdioCollector {
      onStreamFinished: {
        try { ask.models = JSON.parse(text) } catch (e) { ask.models = [] }
        var saved = choice.text().trim()
        var known = ask.models.some(function(m) { return m.id === saved })
        ask.chosen = known ? saved : (ask.models.length ? ask.models[0].id : "")
      }
    }
  }
  FileView {
    id: choice
    path: ask.deck ? ask.deck.home + "/.local/state/omarchy/night-city-deck-model" : ""
    blockLoading: true
    printErrors: false
  }

  Surface {
    id: card
    width: parent.width * 0.6
    height: cardBody.implicitHeight + 56
    accent: pal.cyan
    Column {
      id: cardBody
      x: 32; y: 28
      width: parent.width - 64
      spacing: 14
      Caption { text: "ORACLE  //  ASK A MODEL"; color: pal.cyan }
      Label {
        width: parent.width
        text: ask.question || "TYPE A QUESTION"
        wrapMode: Text.Wrap
        maximumLineCount: 3
        font.pixelSize: 26
      }
      Rectangle { width: parent.width; height: 1; color: pal.redLine }
      Caption { visible: ask.models.length === 0; text: "NO MODELS  //  CHECK DECK-MODELS.JSON"; color: pal.yellow }
      Flow {
        width: parent.width
        spacing: 10
        Repeater {
          model: ask.models
          Item {
            id: chip
            required property var modelData
            readonly property bool selected: modelData.id === ask.chosen
            width: chipLabel.implicitWidth + 28
            height: 30
            Rectangle {
              anchors.fill: parent
              color: chip.selected ? Qt.rgba(0.37, 0.96, 1, 0.12) : "transparent"
              border.width: 1
              border.color: chip.selected ? pal.cyan : pal.redFaint
            }
            Caption {
              id: chipLabel
              anchors.centerIn: parent
              text: chip.modelData.name + (chip.modelData.local ? "  //  LOCAL" : "")
              color: chip.selected ? pal.cyan : pal.redDim
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ask.choose(chip.modelData.id) }
          }
        }
      }
    }
  }

  Column {
    id: status
    y: card.height + 28
    width: card.width
    spacing: 8
    Repeater {
      model: ask.failures
      Label { required property string modelData; width: status.width; text: modelData; color: pal.redDim; wrapMode: Text.Wrap; maximumLineCount: 2; font.pixelSize: 14 }
    }
    Caption {
      visible: ask.asked !== "" && ask.error === ""
      text: ask.nameOf(ask.answering || ask.chosen) + (ask.busy ? (ask.answer === "" ? "  //  THINKING" : "  //  ANSWERING") : "")
      color: pal.yellow
      font.pixelSize: 12
      opacity: ask.busy && ask.answer === "" ? pulse.value : 1
      SequentialAnimation {
        id: pulse
        property real value: 1
        running: ask.busy && ask.answer === ""
        loops: Animation.Infinite
        NumberAnimation { target: pulse; property: "value"; to: 0.35; duration: 600 }
        NumberAnimation { target: pulse; property: "value"; to: 1; duration: 600 }
      }
    }
    Label { visible: ask.error !== ""; text: ask.error; color: pal.hot; font.pixelSize: 18 }
  }

  Flickable {
    id: view
    y: status.y + status.implicitHeight + 14
    width: card.width
    height: parent.height - y
    contentHeight: answerText.implicitHeight
    clip: true
    Label {
      id: answerText
      width: view.width
      text: ask.answer
      wrapMode: Text.Wrap
      elide: Text.ElideNone
      lineHeight: 1.25
      font.pixelSize: 20
    }
  }
}

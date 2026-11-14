import QtQuick

// The Night City design tokens. One job per colour:
//   red     chrome, labels, structure        cyan   the active / selected thing
//   yellow  brand mark and alerts only        text   content the user reads
QtObject {
  readonly property color red: "#ff6158"
  readonly property color redLine: Qt.rgba(1, 0.38, 0.345, 0.38)
  readonly property color redFaint: Qt.rgba(1, 0.38, 0.345, 0.12)
  readonly property color redDim: "#9a4a46"
  readonly property color redDeep: "#24100f"
  readonly property color hot: "#ff4655"
  readonly property color cyan: "#5ef6ff"
  readonly property color cyanDim: "#3a9aa2"
  readonly property color yellow: "#fcee0a"
  readonly property color green: "#3df5a0"
  readonly property color ink: "#0b0a0f"
  readonly property color surface: Qt.rgba(0.047, 0.039, 0.059, 0.94)
  readonly property color text: "#ece4da"
  readonly property color textDim: "#a8979c"

  readonly property string display: "NightCity UI"
  readonly property string mono: "NightCity UI"

  // Motion, per Omarchy's guide: quick in, quicker out, never from zero scale.
  readonly property int enterMs: 180
  readonly property int exitMs: 120
}

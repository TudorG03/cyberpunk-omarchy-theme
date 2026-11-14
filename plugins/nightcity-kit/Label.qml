import QtQuick

// Body and title text: plain, natively rendered NightCity UI.
Text {
  textFormat: Text.PlainText
  renderType: Text.NativeRendering
  font.family: "NightCity UI"
  font.pixelSize: 15
  color: "#ece4da"
  elide: Text.ElideRight
}

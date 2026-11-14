import QtQuick
import qs.Commons

// While enabled: NightCity UI across the shell, at a size it stays crisp at.
// A machine-level ~/.config/omarchy/shell.toml base-size wins over the theme's,
// and Rajdhani at 12px is a blur, so the size is held here and given back on exit.
// Only the shell changes: terminals and apps keep their own fonts. Icon glyphs fall back to the system monospace.
Item {
  property var shell: null

  readonly property int size: 15
  property int savedSize: 12

  Component.onCompleted: {
    savedSize = Style.fontBaseSize
    Style.fontFamily = "NightCity UI"
    Style.fontBaseSize = size
  }
  Component.onDestruction: {
    Style.fontFamily = "monospace"
    Style.fontBaseSize = savedSize
  }

  // A theme or shell.toml reload re-applies the configured size; take it back.
  Connections {
    target: Style
    function onFontBaseSizeChanged() {
      if (Style.fontBaseSize !== size) {
        savedSize = Style.fontBaseSize
        Qt.callLater(function() { Style.fontBaseSize = size })
      }
    }
  }
}

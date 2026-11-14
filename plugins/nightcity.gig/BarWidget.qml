import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons
import qs.Ui
import "../nightcity-kit"

// The focused window as the active gig: app above, title below, typed in on change.
BarWidget {
  id: root
  moduleName: "nightcity.gig"

  Pal { id: pal }

  readonly property var toplevel: ToplevelManager.activeToplevel
  readonly property string app: {
    var id = toplevel ? String(toplevel.appId || "") : ""
    // Web apps: chrome-web.whatsapp.com__-Default -> whatsapp
    var web = id.match(/^(?:chrome|chromium|brave)-(?:www\.|web\.)?([^._]+)/)
    if (web) return web[1]
    return id.split(".").pop() || id
  }
  readonly property string title: toplevel ? (toplevel.title || toplevel.appId || "") : ""
  readonly property int maxLabelWidth: Number(setting("maxWidth", 440))

  property int typed: 0
  onTitleChanged: { typed = 0; typer.restart() }
  Timer {
    id: typer
    interval: 12
    repeat: true
    onTriggered: {
      root.typed = Math.min(root.title.length, root.typed + 3)
      if (root.typed >= root.title.length) stop()
    }
  }

  visible: title !== "" && !vertical
  implicitWidth: visible ? Math.min(maxLabelWidth, Math.max(head.implicitWidth, label.implicitWidth)) + 30 : 0
  implicitHeight: barSize

  Rectangle {
    x: 6
    anchors.verticalCenter: parent.verticalCenter
    width: 1
    height: 18
    color: pal.redLine
  }

  Column {
    x: 18
    width: parent.width - 22
    anchors.verticalCenter: parent.verticalCenter
    spacing: -2

    Caption {
      id: head
      text: "ACTIVE GIG  //  " + root.app
      font.pixelSize: 10
    }
    Label {
      id: label
      width: parent.width
      text: root.title.substring(0, root.typed)
      font.pixelSize: 14
    }
  }

  MouseArea {
    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
    onClicked: function(mouse) {
      if (!root.toplevel) return
      if (mouse.button === Qt.MiddleButton) root.toplevel.close()
      else root.toplevel.activate()
    }
    onEntered: if (root.bar) root.bar.showTooltip(root, root.title)
    onExited: if (root.bar) root.bar.hideTooltip(root)
  }
}

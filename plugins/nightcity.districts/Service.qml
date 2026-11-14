import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import "../nightcity-kit"
import "../nightcity-kit/Districts.js" as Districts

// Arriving on a workspace flashes its district, the way the game names a
// neighbourhood as you drive into it. Turn it off with nc-districts.
Item {
  id: root
  property var shell: null

  Pal { id: pal }

  property var district: ["", ""]
  property bool shown: false
  property int lastId: -1
  property bool enabled: true

  function arrive(id) {
    if (id === lastId || id < 1) return
    var first = lastId === -1
    lastId = id
    if (first || !enabled) return
    district = Districts.forWorkspace(id)
    shown = true
    typed = 0
    typer.restart()
    hold.restart()
  }

  property int typed: 0
  Timer {
    id: typer
    interval: 18
    repeat: true
    onTriggered: { root.typed++; if (root.typed >= root.district[0].length) stop() }
  }
  Timer { id: hold; interval: 1400; onTriggered: root.shown = false }

  FileView {
    path: Quickshell.env("HOME") + "/.local/state/omarchy/night-city-districts-off"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: root.enabled = false
    onLoadFailed: root.enabled = true
  }

  Connections {
    target: Hyprland
    function onFocusedWorkspaceChanged() { if (Hyprland.focusedWorkspace) root.arrive(Hyprland.focusedWorkspace.id) }
  }
  Component.onCompleted: if (Hyprland.focusedWorkspace) arrive(Hyprland.focusedWorkspace.id)

  PanelWindow {
    screen: {
      var m = Hyprland.focusedMonitor
      return Quickshell.screens.find(function(s) { return m && s.name === m.name }) || Quickshell.screens[0]
    }
    visible: root.shown || banner.opacity > 0
    anchors { top: true; left: true; right: true }
    margins { top: Style.bar.sizeHorizontal + 60 }
    implicitHeight: 120
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "nightcity-district"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region {}

    Rectangle {
      anchors.centerIn: banner
      width: banner.width + 360
      height: banner.height + 24
      opacity: banner.opacity * 0.55
      gradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: 0; color: "transparent" }
        GradientStop { position: 0.25; color: "#000000" }
        GradientStop { position: 0.75; color: "#000000" }
        GradientStop { position: 1; color: "transparent" }
      }
    }

    Column {
      id: banner
      anchors.horizontalCenter: parent.horizontalCenter
      spacing: 2
      opacity: root.shown ? 1 : 0
      Behavior on opacity { NumberAnimation { duration: Style.duration(root.shown ? 120 : 380) } }

      Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 12
        Rectangle { width: 40; height: 2; color: pal.yellow; anchors.verticalCenter: parent.verticalCenter }
        Caption { text: "ENTERING DISTRICT"; color: pal.yellow; font.pixelSize: 13; font.letterSpacing: 4; style: Text.Outline; styleColor: Qt.rgba(0, 0, 0, 0.6) }
        Rectangle { width: 40; height: 2; color: pal.yellow; anchors.verticalCenter: parent.verticalCenter }
      }
      Text {
        anchors.horizontalCenter: parent.horizontalCenter
        textFormat: Text.PlainText
        renderType: Text.NativeRendering
        text: root.district[0].substring(0, root.typed)
        color: pal.text
        style: Text.Outline
        styleColor: Qt.rgba(0, 0, 0, 0.55)
        font.family: pal.display; font.weight: Font.Bold; font.pixelSize: 54; font.letterSpacing: 6
      }
      Caption {
        anchors.horizontalCenter: parent.horizontalCenter
        text: "//  " + root.district[1] + "  //"
        color: pal.cyan
        style: Text.Outline
        styleColor: Qt.rgba(0, 0, 0, 0.6)
        font.pixelSize: 15
        font.letterSpacing: 3
      }
    }
  }
}

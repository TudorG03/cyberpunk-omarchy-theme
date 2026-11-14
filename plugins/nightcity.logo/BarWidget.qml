import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.Commons
import qs.Ui
import "../nightcity-kit"
import "../nightcity-kit/Districts.js" as Districts

// The yellow NC tag (opens the Omarchy menu), the current district beside it,
// and the rail along the bar's lower edge.
BarWidget {
  id: root
  moduleName: "nightcity.logo"

  Pal { id: pal }

  property bool hovered: mouse.containsMouse
  property bool glitching: false
  readonly property var district: Districts.forWorkspace(Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 0)

  implicitWidth: tag.width + place.implicitWidth + 30
  implicitHeight: barSize

  // Now and then the tag drops a frame, like a cheap shard reader.
  Timer {
    interval: 14000 + Math.random() * 20000
    running: true
    repeat: true
    onTriggered: {
      interval = 14000 + Math.random() * 20000
      root.glitching = true
      glitchEnd.restart()
    }
  }
  Timer { id: glitchEnd; interval: 120; onTriggered: root.glitching = false }

  Item {
    id: tag
    x: 10
    width: 52
    height: 20
    anchors.verticalCenter: parent.verticalCenter

    Chamfer {
      anchors.fill: parent
      cut: 6
      cutTL: false; cutTR: true; cutBR: false; cutBL: true
      fill: root.hovered ? Qt.lighter(pal.yellow, 1.08) : pal.yellow
      Behavior on fill { ColorAnimation { duration: Style.duration(140) } }
    }
    Chamfer {
      anchors.fill: parent
      anchors.leftMargin: -2
      anchors.rightMargin: 2
      visible: root.glitching
      cut: 6
      cutTL: false; cutTR: true; cutBR: false; cutBL: true
      stroke: pal.cyan
    }
    Label {
      anchors.centerIn: parent
      anchors.horizontalCenterOffset: root.glitching ? 1.5 : 0
      text: "NC//"
      color: pal.ink
      font.weight: Font.Bold
      font.pixelSize: 15
      font.letterSpacing: 0.5
    }
  }

  Caption {
    id: place
    anchors.left: tag.right
    anchors.leftMargin: 10
    anchors.verticalCenter: parent.verticalCenter
    text: root.glitching ? "SIGNAL LOST" : root.district[0]
    color: root.glitching ? pal.hot : pal.red
    font.pixelSize: 12
    font.letterSpacing: 2.2
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    cursorShape: Qt.PointingHandCursor
    onClicked: function(event) {
      if (!root.bar) return
      if (event.button === Qt.MiddleButton) root.bar.run("xdg-terminal-exec")
      else if (event.button === Qt.RightButton) root.bar.run("omarchy-shell shell toggle omarchy.menu '{\"menu\":\"root\"}'")
      else root.bar.run("omarchy-shell shell toggle nightcity.deck '{}'")
    }
    onEntered: if (root.bar) root.bar.showTooltip(root, root.district.join("  //  ") + "  //  CLICK DECK  //  RIGHT-CLICK MENU")
    onExited: if (root.bar) root.bar.hideTooltip(root)
  }

  // The rail: a hairline on the bar's lower edge with lit runs under the
  // ends and the clock, drawn on the bar's full-width surface.
  Item {
    id: rail
    readonly property Item host: root.QsWindow.window ? root.QsWindow.window.contentItem : null
    parent: host ? host : root
    visible: host !== null && root.bar && !root.vertical && root.bar.position === "top"
    x: 0
    y: root.barSize - 1
    z: 100
    width: host ? host.width : 0
    height: 2

    Rectangle { width: parent.width; height: 1; color: pal.red; opacity: 0.16 }
    Rectangle {
      width: 420; height: 1
      gradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: 0; color: pal.red }
        GradientStop { position: 1; color: "transparent" }
      }
    }
    Rectangle {
      x: parent.width - 420; width: 420; height: 1
      gradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: 0; color: "transparent" }
        GradientStop { position: 1; color: pal.red }
      }
    }
    Rectangle {
      x: parent.width / 2 - 140; width: 280; height: 1
      gradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: 0; color: "transparent" }
        GradientStop { position: 0.5; color: pal.cyan }
        GradientStop { position: 1; color: "transparent" }
      }
      opacity: 0.8
    }
    // Two small notches marking the ends of the lit runs.
    Rectangle { x: 0; width: 18; height: 2; color: pal.red }
    Rectangle { x: parent.width - 18; width: 18; height: 2; color: pal.red }
  }
}

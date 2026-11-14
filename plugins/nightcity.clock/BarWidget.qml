import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons
import qs.Ui
import "../nightcity-kit"

// Time and date between brackets; click (or SUPER+ALT+C) for the calendar.
BarWidget {
  id: root
  moduleName: "nightcity.clock"

  Pal { id: pal }

  property date now: new Date()
  Timer { interval: 1000; running: true; repeat: true; onTriggered: root.now = new Date() }

  implicitWidth: body.implicitWidth + 40
  implicitHeight: barSize

  // Brackets either side, like a selected menu header.
  Repeater {
    model: [0, 1]
    Item {
      required property int modelData
      x: modelData === 0 ? 4 : root.width - 10
      width: 6
      height: 20
      anchors.verticalCenter: parent.verticalCenter
      opacity: hover.containsMouse || root.calendarOpen ? 1 : 0.6
      Behavior on opacity { NumberAnimation { duration: Style.duration(160) } }
      Rectangle { x: parent.modelData === 0 ? 0 : 5; width: 1; height: parent.height; color: pal.red }
      Rectangle { x: parent.modelData === 0 ? 0 : 1; width: 5; height: 1; color: pal.red }
      Rectangle { x: parent.modelData === 0 ? 0 : 1; y: parent.height - 1; width: 5; height: 1; color: pal.red }
    }
  }

  Row {
    id: body
    anchors.centerIn: parent
    spacing: 10

    Label {
      anchors.verticalCenter: parent.verticalCenter
      text: Qt.formatTime(root.now, "HH:mm")
      color: pal.red
      font.weight: Font.Bold
      font.pixelSize: 21
      font.letterSpacing: 0.5
    }
    Caption {
      anchors.verticalCenter: parent.verticalCenter
      anchors.verticalCenterOffset: 1
      text: Qt.locale().dayName(root.now.getDay(), Locale.ShortFormat) + "  " + Qt.formatDate(root.now, "dd.MM")
      color: pal.redDim
      font.pixelSize: 12
    }
  }

  MouseArea {
    id: hover
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.toggleCalendar()
    onEntered: if (root.bar && !root.calendarOpen) root.bar.showTooltip(root, Qt.formatDate(root.now, "dddd, d MMMM yyyy").toUpperCase())
    onExited: if (root.bar) root.bar.hideTooltip(root)
  }

  ShellIpc {
    target: "nightcity.clock"
    function calendar(): void { root.toggleCalendar() }
  }

  // Calendar.
  property bool calendarOpen: false
  property date shownMonth: new Date()

  function toggleCalendar() {
    if (root.bar) root.bar.hideTooltip(root)
    shownMonth = new Date()
    calendarOpen = !calendarOpen
  }

  function isoWeek(d) {
    var t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()))
    var day = t.getUTCDay() || 7
    t.setUTCDate(t.getUTCDate() + 4 - day)
    var yearStart = new Date(Date.UTC(t.getUTCFullYear(), 0, 1))
    return Math.ceil(((t - yearStart) / 86400000 + 1) / 7)
  }

  function monthCells() {
    var first = new Date(shownMonth.getFullYear(), shownMonth.getMonth(), 1)
    var lead = (first.getDay() + 6) % 7
    var days = new Date(shownMonth.getFullYear(), shownMonth.getMonth() + 1, 0).getDate()
    var cells = []
    for (var i = 0; i < lead; i++) cells.push(0)
    for (var d = 1; d <= days; d++) cells.push(d)
    while (cells.length % 7) cells.push(0)
    return cells
  }

  PanelWindow {
    screen: root.QsWindow.window ? root.QsWindow.window.screen : null
    visible: root.calendarOpen || !card.gone
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "nightcity-panel"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.calendarOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    onVisibleChanged: if (visible) calKeys.forceActiveFocus()
    Item {
      id: calKeys
      anchors.fill: parent
      focus: true
      Keys.onEscapePressed: root.calendarOpen = false
      Keys.onLeftPressed: root.shownMonth = new Date(root.shownMonth.getFullYear(), root.shownMonth.getMonth() - 1, 1)
      Keys.onRightPressed: root.shownMonth = new Date(root.shownMonth.getFullYear(), root.shownMonth.getMonth() + 1, 1)
    }
    MouseArea { anchors.fill: parent; enabled: root.calendarOpen; onClicked: root.calendarOpen = false }

    Surface {
      id: card
      shown: root.calendarOpen
      width: 344
      height: calBody.implicitHeight + 40
      x: (parent.width - width) / 2
      y: root.barSize + 10
      transformOrigin: Item.Top
      MouseArea { anchors.fill: parent }

      Column {
        id: calBody
        x: 22; y: 20
        width: parent.width - 44
        spacing: 12

        Item {
          width: parent.width
          height: 28
          Label {
            anchors.verticalCenter: parent.verticalCenter
            text: Qt.locale().monthName(root.shownMonth.getMonth()).toUpperCase()
            color: pal.red
            font.weight: Font.Bold
            font.pixelSize: 22
            font.letterSpacing: 2
          }
          Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10
            Caption {
              anchors.verticalCenter: parent.verticalCenter
              text: String(root.shownMonth.getFullYear())
              color: pal.redDim
              font.pixelSize: 13
            }
            Repeater {
              model: [-1, 1]
              Item {
                required property int modelData
                width: 24; height: 22
                Chamfer {
                  anchors.fill: parent
                  cut: 5
                  stroke: arrow.containsMouse ? pal.red : pal.redLine
                  fill: arrow.containsMouse ? pal.redFaint : "transparent"
                }
                Label {
                  anchors.centerIn: parent
                  text: parent.modelData < 0 ? "‹" : "›"
                  color: pal.red
                  font.pixelSize: 17
                  font.weight: Font.Bold
                }
                MouseArea {
                  id: arrow
                  anchors.fill: parent
                  hoverEnabled: true
                  cursorShape: Qt.PointingHandCursor
                  onClicked: root.shownMonth = new Date(root.shownMonth.getFullYear(), root.shownMonth.getMonth() + parent.modelData, 1)
                }
              }
            }
          }
        }

        Rectangle { width: parent.width; height: 1; color: pal.redLine }

        Grid {
          columns: 7
          readonly property real cell: calBody.width / 7
          Repeater {
            model: ["MO", "TU", "WE", "TH", "FR", "SA", "SU"]
            Caption {
              required property string modelData
              width: parent.cell
              height: 22
              horizontalAlignment: Text.AlignHCenter
              text: modelData
              font.pixelSize: 10
            }
          }
          Repeater {
            model: root.monthCells()
            Item {
              id: day
              required property int modelData
              readonly property bool today: modelData === root.now.getDate()
                && root.shownMonth.getMonth() === root.now.getMonth()
                && root.shownMonth.getFullYear() === root.now.getFullYear()
              width: parent.cell
              height: 32
              Chamfer {
                visible: day.today || (dayHover.containsMouse && day.modelData > 0)
                anchors.centerIn: parent
                width: 34; height: 26
                cut: 5
                fill: day.today ? pal.cyan : pal.redFaint
              }
              Label {
                anchors.centerIn: parent
                visible: day.modelData > 0
                text: day.modelData < 10 ? "0" + day.modelData : day.modelData
                color: day.today ? pal.ink : pal.text
                opacity: day.today ? 1 : 0.88
                font.weight: day.today ? Font.Bold : Font.Normal
                font.pixelSize: 15
              }
              MouseArea { id: dayHover; anchors.fill: parent; hoverEnabled: true }
            }
          }
        }

        Rectangle { width: parent.width; height: 1; color: pal.redLine }
        Item {
          width: parent.width
          height: 16
          Caption { text: "WEEK " + root.isoWeek(root.now) + "  //  DAY " + Math.ceil((root.now - new Date(root.now.getFullYear(), 0, 1)) / 86400000) }
          Caption { anchors.right: parent.right; text: "UTC " + root.now.toISOString().substr(11, 5); color: pal.cyanDim }
        }
      }
    }
  }
}

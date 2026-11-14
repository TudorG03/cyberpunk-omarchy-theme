import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.Commons

// Quiet HUD sounds: a blip on workspace switches and a ping when a notification
// appears (never during Do Not Disturb). `nc-sfx` mutes them all; other
// scripts can play one with `omarchy-shell nightcity.sfx play <name>`.
Item {
  id: root
  property var shell: null

  readonly property string home: Quickshell.env("HOME")
  readonly property string dir: home + "/.config/omarchy/themes/night-city/sfx/"
  readonly property string muteFile: home + "/.local/state/omarchy/night-city-sfx-off"
  readonly property string notifyDir: home + "/.local/state/omarchy/notifications/"

  property int liveCount: -1
  property bool quiet: false
  property real lastBlip: 0

  function play(name) {
    // The mute check runs in the shell so toggling never needs a reload.
    Quickshell.execDetached(["sh", "-c", "[ -e \"$1\" ] || exec pw-play --volume=0.4 \"$2\"", "_", muteFile, dir + name + ".wav"])
  }

  ShellIpc {
    target: "nightcity.sfx"
    function play(name: string): void { root.play(name) }
  }

  Connections {
    target: Hyprland
    function onRawEvent(event) {
      var name = event ? String(event.name) : ""
      if (name === "workspacev2" && Date.now() - root.lastBlip > 120) {
        root.lastBlip = Date.now()
        root.play("blip")
      } else if (name === "urgent") {
        root.play("ping")
      }
    }
  }

  FileView {
    path: root.notifyDir + "quiet.json"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: {
      try {
        var q = JSON.parse(text())
        root.quiet = Array.isArray(q) ? q.indexOf("dnd") >= 0 : q.dnd === true
      } catch (e) { root.quiet = false }
    }
  }

  FileView {
    path: root.notifyDir + "live.json"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: {
      var n = 0
      try { n = JSON.parse(text()).length } catch (e) { return }
      if (root.liveCount >= 0 && n > root.liveCount && !root.quiet) root.play("ping")
      root.liveCount = n
    }
  }
}

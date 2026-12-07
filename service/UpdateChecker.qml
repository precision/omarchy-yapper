import QtQuick
import Quickshell
import Quickshell.Io
import "../ui/Format.js" as Format

// Periodic check for plugin git updates and daemon pin version mismatch.
Item {
  id: root
  property string pluginId: ""
  property string helperPath: ""
  property string pluginDir: ""
  property string daemonLatest: ""
  property string daemonVersion: ""
  property bool enabled: true

  property bool checking: false
  property int pluginUpdateCount: 0
  property var pluginUpdateLog: []
  property string lastChecked: ""
  property string updateError: ""

  readonly property bool daemonUpdateAvailable: daemonLatest !== "" && daemonVersion !== "" && Format.compareVersions(daemonLatest, daemonVersion) > 0
  readonly property bool pluginUpdateAvailable: pluginUpdateCount > 0
  readonly property bool updateAvailable: daemonUpdateAvailable || pluginUpdateAvailable

  function checkForUpdates() {
    if (root.checking) return
    root.checking = true
    root.updateError = ""
    pluginCheck.running = true
  }

  function updatePlugin() {
    Quickshell.execDetached(["/usr/bin/xdg-terminal-exec", "-e", "/usr/share/omarchy/bin/omarchy", "plugin", "update", root.pluginId])
  }

  Process {
    id: pluginCheck
    property string out: ""
    command: ["/usr/bin/python3", "-I", root.helperPath, "plugin-check", root.pluginDir]
    stdout: SplitParser { splitMarker: ""; onRead: function(d) { if (pluginCheck.out.length < 16384) pluginCheck.out += d } }
    onStarted: out = ""
    onExited: function() {
      var r = null
      try { r = JSON.parse(pluginCheck.out) } catch (e) { r = null }
      if (r && r.error) root.updateError = String(r.error)
      root.pluginUpdateCount = r ? (Number(r.behind) || 0) : 0
      root.pluginUpdateLog = r && Array.isArray(r.log) ? r.log.map(String) : []
      root.lastChecked = new Date().toLocaleTimeString(Qt.locale(), "HH:mm")
      root.checking = false
    }
  }

  Timer {
    interval: 6 * 60 * 60 * 1000
    repeat: true
    running: root.enabled
    triggeredOnStart: false
    onTriggered: root.checkForUpdates()
  }

  Timer {
    interval: 45 * 1000
    running: root.enabled
    onTriggered: root.checkForUpdates()
  }
}

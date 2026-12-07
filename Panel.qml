import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Yapper in the bar: the glyph with the unread count, and the popup under
// it (`looks/omarchy/PopupContent.qml`). Session and room state live in
// Service.qml, shared with the app window.
Panel {
  id: root
  moduleName: "marcho78.yapper"
  ipcTarget: "marcho78.yapper"
  manageIpc: false
  property string fixedEdge: "center"
  readonly property bool vertical: bar ? bar.vertical : false
  readonly property int barSize: bar ? bar.barSize : Style.bar.sizeHorizontal

  readonly property var service: (bar && bar.shell && typeof bar.shell.serviceFor === "function")
    ? bar.shell.serviceFor("marcho78.yapper") : null
  readonly property bool loggedIn: service ? service.loggedIn : false
  readonly property int unreadTotal: service ? service.unreadTotal : 0
  readonly property int mentionTotal: {
    var n = 0
    if (service) for (var i = 0; i < service.rooms.length; i++) n += Number(service.rooms[i].highlights) || 0
    return n
  }
  readonly property string stateText: service ? service.stateText : "Starting…"
  readonly property string glyph: "󰭹"
  readonly property string unreadLabel: root.unreadTotal > 99 ? "99+" : (root.unreadTotal > 0 ? String(root.unreadTotal) : "")
  readonly property string horizontalStatusLabel: {
    var parts = []
    if (root.unreadLabel !== "") parts.push(root.unreadLabel)
    if (root.service && root.service.updateAvailable) parts.push("󰚰")
    if (root.service && root.service.needsVerification) parts.push("󰀦")
    return parts.join(" ")
  }
  readonly property real openPanelIndicatorWidth: !root.vertical && root.horizontalStatusLabel !== "" ? button.paintedContentWidth : 0
  onBarChanged: if (bar && content.status === Loader.Null) content.load()
  readonly property var body: content.item

  implicitWidth: root.vertical ? root.barSize : button.implicitWidth
  implicitHeight: root.vertical ? button.implicitHeight : root.barSize

  function openRoom(r) { if (root.body) root.body.openRoom(r) }

  onOpenedChanged: {
    if (opened && service) { service.ensureDaemon(); if (service.loggedIn) service.refresh() }
  }

  IpcHandler {
    target: root.ipcTarget
    function open(): void { root.open() }
    function close(): void { root.close() }
    function toggle(): void { root.toggle() }
    function status(): string {
      var s = root.service
      return JSON.stringify({
        installed: s ? s.installed : false, connected: s ? s.connected : false, loggedIn: root.loggedIn,
        userId: s ? (s.userId || null) : null, syncing: s ? s.status.syncing === true : false,
        unread: root.unreadTotal, rooms: s ? s.rooms.length : 0, invites: s ? s.invites.length : 0, opened: root.opened
      })
    }
    function refresh(): void { if (root.service) root.service.refresh() }
    // The daemon, for scripts and tests: omarchy-shell marcho78.yapper installDaemon bin|source
    function installDaemon(kind: string): string {
      if (!root.service) return "no service"
      if (kind !== "bin" && kind !== "source") return "kind must be bin or source"
      root.service.installDaemon(kind)
      return "installing " + root.service.daemonPinVersion + " (" + kind + ") in a terminal"
    }
    function updateDaemon(kind: string): string {
      if (!root.service) return "no service"
      if (!root.service.daemonUpdateAvailable) return "no update"
      root.service.updateDaemon(kind === "source" ? "source" : "bin")
      return "installing " + root.service.daemonLatest + " in a terminal"
    }
    function stopDaemon(): string { if (!root.service) return "no service"; root.service.stopDaemon(); return "stopping" }
    function startDaemon(): string { if (!root.service) return "no service"; root.service.startDaemon(); return "starting" }
    function daemonStatus(): string {
      var s = root.service
      return JSON.stringify(s ? { package: s.daemonPackage, version: s.daemonPackageVersion, installed: s.installed, active: s.daemonActive, connected: s.connected, install: s.installState, pending: s.installPending, pin: s.daemonPinVersion, pinCommit: s.daemonPinCommit } : {})
    }
    // Open the popup on a room: omarchy-shell marcho78.yapper room '!id:server'
    function room(id: string): string {
      var r = root.service ? root.service.roomById(id) : null
      if (!r) return "unknown room"
      root.open()
      root.openRoom(r)
      return r.name
    }
    function app(): void { if (root.service) root.service.openWindow() }
    // Open the window onto something: omarchy-shell marcho78.yapper show '{"settings":"daemon"}'
    function show(payload: string): string {
      if (!root.service) return "no service"
      var p = null
      try { p = JSON.parse(payload) } catch (e) { return "payload must be JSON" }
      root.service.openWindow(p)
      return "opened"
    }
    function checkUpdates(): string {
      if (!root.service) return "no service"
      root.service.checkForUpdates()
      return "checking"
    }
    function updates(): string {
      var s = root.service
      return JSON.stringify(s ? { daemon: s.daemonVersion, daemonLatest: s.daemonLatest, daemonUpdate: s.daemonUpdateAvailable, pluginBehind: s.pluginUpdateCount, pluginUpdate: s.pluginUpdateAvailable, lastChecked: s.lastChecked, error: s.updateError, checking: s.checking } : {})
    }
  }

  // ---------- bar button ----------

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.glyph
    labelText: root.vertical ? "" : root.horizontalStatusLabel
    active: root.mentionTotal > 0 || (root.service ? root.service.needsVerification : false)
    dimmed: !root.loggedIn
    tooltipText: "Yapper: " + root.stateText + (root.unreadTotal > 0 ? " · " + root.unreadTotal + " unread" : "") + (root.service && root.service.updateAvailable ? " · update available" : "") + (root.service && root.service.needsVerification ? " · device not verified" : "")
    onPressed: function(b) {
      if (b === Qt.MiddleButton) { if (root.service) root.service.openWindow() }
      else root.toggle()
    }

    Rectangle {
      visible: root.vertical && (root.unreadTotal > 0 || (root.service ? root.service.updateAvailable : false))
      anchors.top: parent.top
      anchors.right: parent.right
      anchors.topMargin: Style.space(3)
      anchors.rightMargin: Style.space(3)
      width: Style.space(5)
      height: Style.space(5)
      radius: width / 2
      color: root.mentionTotal > 0 ? (root.bar ? root.bar.urgent : Commons.Color.urgent) : Commons.Color.accent
    }
  }

  // ---------- popup ----------

  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    focusTarget: keyCatcher
    contentWidth: panel.fittedContentWidth(Style.space(420))
    contentHeight: panel.fittedContentHeight(content.item ? content.item.implicitHeight : 0, Style.space(640))

    PanelKeyCatcher {
      id: keyCatcher
      anchors.fill: parent
      blocked: content.item ? content.item.hasTextFocus : false
      onCloseRequested: { if (!content.item || !content.item.handleClose()) root.close() }
      onTabRequested: function(direction) { root.switchPanel(direction) }

      Loader {
        id: content
        width: parent.width
        function load() {
          // The host hands `bar` over after creating the panel; the body
          // reads it from its first frame, so wait for it.
          if (!root.bar) return
          setSource("looks/omarchy/PopupContent.qml", {
            service: Qt.binding(function() { return root.service }),
            bar: Qt.binding(function() { return root.bar }),
            opened: Qt.binding(function() { return root.opened })
          })
        }
        Component.onCompleted: load()
        onLoaded: item.closeRequested.connect(function() { root.close() })
        onStatusChanged: if (status === Loader.Error) console.log("[yapper] popup body failed to load: " + source)
      }
    }
  }
}

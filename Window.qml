import QtQuick
import qs.Commons

// Yapper as an app window (`looks/omarchy/Window.qml`).
//
//   omarchy-shell shell summon marcho78.yapper '{}'   # open
//   omarchy-shell shell toggle marcho78.yapper '{}'   # toggle
//   omarchy-shell shell hide marcho78.yapper          # close
//
// The payload may carry { room, thread, settings, pick, info, search, people, space }.
Item {
  id: root
  property var shell: null
  property var service: null
  readonly property var window: content.item

  // Remember an open request that arrives before the window has loaded.
  property string pendingPayload: ""
  property bool pendingOpen: false

  function open(payloadJson) {
    if (content.item) { content.item.open(payloadJson) }
    else { root.pendingOpen = true; root.pendingPayload = payloadJson || "" }
  }
  function close() { if (content.item) content.item.close() }

  Loader {
    id: content
    Component.onCompleted: setSource("looks/omarchy/Window.qml", {
      shell: Qt.binding(function() { return root.shell }),
      service: Qt.binding(function() { return root.service })
    })
    onLoaded: if (root.pendingOpen) { root.pendingOpen = false; item.open(root.pendingPayload) }
    onStatusChanged: if (status === Loader.Error) console.log("[yapper] window failed to load: " + source)
  }
}

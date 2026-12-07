import QtQuick
import qs.Commons

// Mouse-wheel and touchpad scrolling with high-resolution angleDelta scaling
// and Qt.ScrollEnd kinetic flick() momentum for Flickable/ListView panes.
WheelHandler {
  id: root

  required property Flickable flickable
  property real stepHeight: Style.spacing.popupRowHeight
  property real touchpadScale: 0.5
  property real minFlickVelocity: 150

  signal scrolledUp()

  property real _lastMs: 0
  property real _velY: 0

  acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
  target: null

  onWheel: function(event) {
    var isTouchpad = event.device.type === PointerDevice.TouchPad
      || event.pixelDelta.y !== 0
      || event.phase !== Qt.NoScrollPhase
    var now = Date.now()

    if (isTouchpad && event.phase === Qt.ScrollBegin) {
      root.flickable.cancelFlick()
      root._velY = 0
    }

    if (isTouchpad && event.phase === Qt.ScrollEnd) {
      if (now - root._lastMs < 100 && Math.abs(root._velY) > root.minFlickVelocity) {
        var cap = root.flickable.maximumFlickVelocity
        var v = Math.max(-cap, Math.min(cap, root._velY))
        if (v > 0) root.scrolledUp()
        root.flickable.flick(0, v)
      }
      root._velY = 0
      event.accepted = true
      return
    }

    var delta = isTouchpad
      ? (event.angleDelta.y !== 0 ? event.angleDelta.y * root.touchpadScale : event.pixelDelta.y * Style.touchpadScrollFactor)
      : (event.angleDelta.y / 120 * root.stepHeight * 3)
    if (delta === 0) { event.accepted = false; return }

    if (isTouchpad) {
      var dt = Math.max(4, now - root._lastMs)
      var vNow = (delta / dt) * 1000
      root._velY = (dt > 120 || event.phase === Qt.ScrollBegin) ? vNow : (root._velY * 0.4 + vNow * 0.6)
      root._lastMs = now
    } else {
      root._velY = 0
    }

    root.flickable.cancelFlick()
    if (delta > 0) root.scrolledUp()
    Util.clampContentY(root.flickable, root.flickable.contentY - delta)
    event.accepted = true
  }
}

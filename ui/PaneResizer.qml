import QtQuick
import qs.Commons

// Draggable vertical divider for resizing an adjacent pane horizontally.
MouseArea {
  id: root
  property Item coordSpace: parent
  property real currentWidth: 0
  property real minWidth: Style.space(80)
  property real maxWidth: Style.space(700)
  property bool inverted: false

  signal dragged(real width)
  signal finished()
  signal reset()

  z: 10
  width: Style.space(8)
  hoverEnabled: true
  preventStealing: true
  cursorShape: Qt.SplitHCursor

  property real _startX: 0
  property real _startWidth: 0

  onPressed: function(mouse) {
    _startX = mapToItem(root.coordSpace, mouse.x, 0).x
    _startWidth = root.currentWidth
  }
  onPositionChanged: function(mouse) {
    if (!pressed) return
    var dx = mapToItem(root.coordSpace, mouse.x, 0).x - _startX
    var next = _startWidth + (root.inverted ? -dx : dx)
    root.dragged(Math.max(root.minWidth, Math.min(root.maxWidth, next)))
  }
  onReleased: root.finished()
  onCanceled: root.finished()
  onDoubleClicked: root.reset()
}

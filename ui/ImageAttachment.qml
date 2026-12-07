import QtQuick
import qs.Commons
import "Format.js" as Format

// Image attachment: thumbnail sized by the sender's dimensions.
Item {
  id: root
  property var attachment: null
  property string thumbPath: ""
  property bool fetching: false
  property string fetchError: ""
  property bool alignRight: false
  property color fg: Commons.Color.foreground
  property string fontFamily: Style.font.family
  signal openRequested()

  implicitHeight: imageFrame.height

  Rectangle {
    id: imageFrame
    readonly property real maxW: Math.min(parent.width, Style.space(420))
    readonly property real srcW: root.attachment && root.attachment.width ? Number(root.attachment.width) : 4
    readonly property real srcH: root.attachment && root.attachment.height ? Number(root.attachment.height) : 3
    readonly property real ratio: Math.max(0.2, Math.min(3, srcH / srcW))
    anchors.right: root.alignRight ? parent.right : undefined
    anchors.left: root.alignRight ? undefined : parent.left
    width: Math.min(maxW, thumb.status === Image.Ready ? Math.max(Style.space(120), thumb.implicitWidth) : maxW)
    height: Math.min(Style.space(420), Math.round(width * ratio))
    radius: Style.space(10)
    color: Util.alpha(root.fg, 0.08)
    clip: true

    Image {
      id: thumb
      anchors.fill: parent
      source: root.thumbPath !== "" ? "file://" + root.thumbPath : ""
      fillMode: Image.PreserveAspectCrop
      asynchronous: true
      sourceSize.width: 1280
    }
    Column {
      anchors.centerIn: parent
      visible: thumb.status !== Image.Ready
      spacing: Style.space(4)
      Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: "󰋩"
        color: root.fg; opacity: 0.4
        font.family: root.fontFamily; font.pixelSize: Style.font.display
      }
      Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: root.fetchError !== "" ? root.fetchError : (root.fetching || root.thumbPath === "" ? "Loading…" : "")
        color: root.fg; opacity: 0.5
        font.family: root.fontFamily; font.pixelSize: Style.font.caption
      }
    }
    MouseArea {
      anchors.fill: parent
      cursorShape: Qt.PointingHandCursor
      onClicked: root.openRequested()
      hoverEnabled: true
      onEntered: caption.opacity = 1
      onExited: caption.opacity = 0
    }
    // Filename + size on hover
    Rectangle {
      id: caption
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.bottom: parent.bottom
      height: captionText.implicitHeight + Style.space(10)
      color: Util.alpha("#000000", 0.55)
      opacity: 0
      Behavior on opacity { NumberAnimation { duration: 120 } }
      Text {
        textFormat: Text.PlainText
        id: captionText
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: Style.space(10)
        anchors.verticalCenter: parent.verticalCenter
        text: root.attachment ? root.attachment.name + (root.attachment.size ? "  ·  " + Format.fileSize(root.attachment.size) : "") : ""
        color: "#ffffff"
        elide: Text.ElideRight
        font.family: root.fontFamily; font.pixelSize: Style.font.caption
      }
    }
  }
}

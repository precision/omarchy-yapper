import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Format.js" as Format

// File / video / audio attachment card with name, size and Open button.
Item {
  id: root
  property var attachment: null
  property bool fetching: false
  property bool alignRight: false
  property color fg: Commons.Color.foreground
  property color accent: Commons.Color.accent
  property string fontFamily: Style.font.family
  property real bodySize: Style.font.body
  property real captionSize: Style.font.caption
  signal openRequested()

  implicitHeight: Style.space(56)

  Rectangle {
    anchors.right: root.alignRight ? parent.right : undefined
    anchors.left: root.alignRight ? undefined : parent.left
    width: Math.min(parent.width, Style.space(360))
    height: Style.space(56)
    radius: Style.space(10)
    color: Util.alpha(root.fg, 0.08)
    border.width: 1
    border.color: Util.alpha(root.fg, 0.15)
    Row {
      anchors.fill: parent
      anchors.margins: Style.space(10)
      spacing: Style.space(10)
      Text {
        anchors.verticalCenter: parent.verticalCenter
        text: root.attachment && root.attachment.kind === "video" ? "󰕧" : (root.attachment && root.attachment.kind === "audio" ? "󰝚" : "󰈔")
        color: root.accent
        font.family: root.fontFamily; font.pixelSize: Style.font.iconLarge
      }
      Column {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - Style.space(10) * 2 - Style.space(28) - openButton.width
        spacing: Style.space(1)
        Text {
          textFormat: Text.PlainText
          width: parent.width
          text: root.attachment ? root.attachment.name : ""
          color: root.fg
          elide: Text.ElideMiddle
          font.family: root.fontFamily; font.pixelSize: root.bodySize
        }
        Text {
          width: parent.width
          text: root.attachment ? ((root.attachment.size ? Format.fileSize(root.attachment.size) : "") + (root.attachment.mime ? "  ·  " + root.attachment.mime : "")) : ""
          color: root.fg; opacity: 0.55
          elide: Text.ElideRight
          font.family: root.fontFamily; font.pixelSize: root.captionSize
        }
      }
      Button {
        id: openButton
        anchors.verticalCenter: parent.verticalCenter
        text: root.fetching ? "…" : "Open"
        iconText: "󰈔"
        bordered: true
        enabled: !root.fetching
        onClicked: root.openRequested()
      }
    }
  }
}

import QtQuick
import QtQuick.Effects
import Quickshell
import qs.Commons
import qs.Commons as Commons
import "Format.js" as Format

// Link preview card with site, title, description, and optional og:image.
Item {
  id: root
  property var service: null
  property var preview: null
  property string url: ""
  property bool bubbles: false
  property bool alignRight: false
  property color fg: Commons.Color.foreground
  property color accent: Commons.Color.accent
  property string fontFamily: Style.font.family
  property real bodySize: Style.font.body
  property real captionSize: Style.font.caption

  implicitHeight: previewCard.implicitHeight

  Rectangle {
    id: previewCard
    anchors.right: root.alignRight ? parent.right : undefined
    anchors.left: root.alignRight ? undefined : parent.left
    width: Math.min(root.bubbles ? parent.width * 0.78 : parent.width, Style.space(440))
    implicitHeight: Math.max(previewCol.implicitHeight + Style.space(20), previewThumb.visible ? previewThumb.height + Style.space(20) : 0)
    radius: Style.space(10)
    color: Util.alpha(root.fg, 0.06)
    border.width: 1
    border.color: Util.alpha(root.fg, 0.14)
    clip: true
    Rectangle { anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom; width: Style.space(3); color: root.accent }
    Column {
      id: previewCol
      anchors.left: parent.left
      anchors.right: previewThumb.visible ? previewThumb.left : parent.right
      anchors.leftMargin: Style.space(14)
      anchors.rightMargin: Style.space(12)
      anchors.verticalCenter: parent.verticalCenter
      spacing: Style.space(2)
      Text {
        textFormat: Text.PlainText
        width: parent.width
        visible: root.preview && !!root.preview.site
        text: root.preview ? String(root.preview.site) : ""
        color: root.fg; opacity: 0.55
        elide: Text.ElideRight
        font.family: root.fontFamily; font.pixelSize: root.captionSize
      }
      Text {
        textFormat: Text.PlainText
        width: parent.width
        text: root.preview ? String(root.preview.title || root.url) : ""
        color: root.fg
        elide: Text.ElideRight
        maximumLineCount: 2
        wrapMode: Text.Wrap
        font.family: root.fontFamily; font.pixelSize: root.bodySize; font.bold: true
      }
      Text {
        textFormat: Text.PlainText
        width: parent.width
        visible: root.preview && !!root.preview.description
        text: root.preview ? String(root.preview.description) : ""
        color: root.fg; opacity: 0.78
        elide: Text.ElideRight
        maximumLineCount: 3
        wrapMode: Text.Wrap
        font.family: root.fontFamily; font.pixelSize: root.captionSize
      }
    }
    // Rounded-square thumbnail from the page's og:image.
    Item {
      id: previewThumb
      readonly property string key: root.preview && root.preview.image ? root.preview.image + "@320" : ""
      readonly property string path: key !== "" && root.service && root.service.avatars[key] ? root.service.avatars[key] : ""
      visible: path !== "" && previewImage.status === Image.Ready
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      anchors.rightMargin: Style.space(10)
      width: Style.space(72)
      height: Style.space(72)
      function fetch() { if (key !== "" && root.service) root.service.resolveAvatar(root.preview.image, 320) }
      onKeyChanged: fetch()
      Component.onCompleted: fetch()
      Image {
        id: previewImage
        anchors.fill: parent
        source: previewThumb.path !== "" ? "file://" + previewThumb.path : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize.width: 320
        sourceSize.height: 320
        visible: false
      }
      Rectangle { id: previewMask; anchors.fill: parent; radius: Style.space(8); visible: false; layer.enabled: true }
      MultiEffect { anchors.fill: parent; source: previewImage; maskEnabled: true; maskSource: previewMask }
    }
    MouseArea {
      anchors.fill: parent
      cursorShape: Qt.PointingHandCursor
      onClicked: { var u = Format.safeUrl(root.url); if (u !== "") Quickshell.execDetached(["/usr/share/omarchy/bin/omarchy-launch-browser", u]) }
    }
  }
}

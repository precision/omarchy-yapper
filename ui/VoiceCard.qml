import QtQuick
import QtMultimedia
import qs.Commons
import qs.Commons as Commons
import "Format.js" as Format

// Voice message: play/pause, the sender's waveform, elapsed / length.
Item {
  id: root
  property var service: null
  property string roomId: ""
  property string eventId: ""
  property var attachment: null
  property bool alignRight: false
  property color fg: Commons.Color.foreground
  property color accent: Commons.Color.accent
  property color bg: Commons.Color.popups.background
  property string fontFamily: Style.font.family
  property real captionSize: Style.font.caption
  signal errorOccurred(string message)

  implicitHeight: Style.space(56)

  Rectangle {
    id: voiceCard
    anchors.right: root.alignRight ? parent.right : undefined
    anchors.left: root.alignRight ? undefined : parent.left
    width: Math.min(parent.width, Style.space(320))
    height: Style.space(56)
    radius: Style.space(10)
    color: Util.alpha(root.fg, 0.08)
    border.width: 1
    border.color: Util.alpha(root.fg, 0.15)

    readonly property int durationMs: root.attachment && root.attachment.duration_ms ? Number(root.attachment.duration_ms) : 0
    readonly property var bars: {
      // 40 bars from however many points the sender gave us.
      var w = root.attachment && root.attachment.waveform ? root.attachment.waveform : []
      var out = []
      if (w.length === 0) { for (var i = 0; i < 40; i++) out.push(0.35); return out }
      for (var b = 0; b < 40; b++) {
        var from = Math.floor(b * w.length / 40), to = Math.max(from + 1, Math.floor((b + 1) * w.length / 40))
        var peak = 0
        for (var j = from; j < to; j++) peak = Math.max(peak, Number(w[j]) || 0)
        out.push(Math.max(0.12, Math.min(1, peak / 1024)))
      }
      return out
    }
    property string path: ""
    property bool loading: false
    readonly property bool playing: player.playbackState === MediaPlayer.PlayingState
    readonly property real progress: player.duration > 0 ? player.position / player.duration : 0
    function toggle() {
      if (playing) { player.pause(); return }
      if (path !== "") { player.play(); return }
      if (loading || !root.service) return
      loading = true
      root.service.download(root.roomId, root.eventId, false, function(r) {
        if (!voiceCard) return
        voiceCard.loading = false
        if (!r.ok) { root.errorOccurred(r.error || "Could not download"); return }
        voiceCard.path = r.result.path
        player.source = "file://" + r.result.path
        player.play()
      })
    }

    MediaDevices { id: outputs }
    MediaPlayer {
      id: player
      audioOutput: AudioOutput {
        volume: root.service ? root.service.voiceVolume : 1
        // The chosen speaker, when it is present; else the default.
        device: {
          var want = root.service ? root.service.voiceOutput : ""
          for (var i = 0; want !== "" && i < outputs.audioOutputs.length; i++)
            if (outputs.audioOutputs[i].id === want) return outputs.audioOutputs[i]
          return outputs.defaultAudioOutput
        }
      }
      onMediaStatusChanged: if (mediaStatus === MediaPlayer.EndOfMedia) { player.stop(); player.position = 0 }
      onErrorOccurred: function(e, msg) { root.errorOccurred("Could not play: " + msg) }
    }

    Row {
      anchors.fill: parent
      anchors.margins: Style.space(10)
      spacing: Style.space(10)
      Rectangle {
        id: playButton
        anchors.verticalCenter: parent.verticalCenter
        width: Style.space(36); height: width; radius: width / 2
        color: playMouse.containsMouse ? Qt.lighter(root.accent, 1.15) : root.accent
        Text {
          anchors.centerIn: parent
          anchors.horizontalCenterOffset: voiceCard.playing ? 0 : 1
          text: voiceCard.loading ? "…" : (voiceCard.playing ? "󰏤" : "󰐊")
          color: root.bg
          font.family: root.fontFamily; font.pixelSize: Style.font.icon
        }
        MouseArea { id: playMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: voiceCard.toggle() }
      }
      Item {
        id: waveArea
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - playButton.width - timeLabel.width - Style.space(20)
        height: Style.space(30)
        Row {
          anchors.fill: parent
          spacing: Math.max(1, (waveArea.width - 40 * Style.space(3)) / 39)
          Repeater {
            model: voiceCard.bars
            delegate: Rectangle {
              required property real modelData
              required property int index
              anchors.verticalCenter: parent.verticalCenter
              width: Style.space(3)
              height: Math.max(Style.space(3), waveArea.height * modelData)
              radius: width / 2
              // Played part in the accent, the rest muted.
              color: index / 40 < voiceCard.progress ? root.accent : Util.alpha(root.fg, 0.35)
            }
          }
        }
        // Click anywhere on the waveform to seek.
        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          onClicked: function(mouse) {
            if (voiceCard.path === "") { voiceCard.toggle(); return }
            player.position = Math.floor(mouse.x / width * player.duration)
            if (!voiceCard.playing) player.play()
          }
        }
      }
      Text {
        id: timeLabel
        anchors.verticalCenter: parent.verticalCenter
        text: (voiceCard.playing || player.position > 0 ? Format.clock(player.position / 1000) + " / " : "") + Format.clock(voiceCard.durationMs / 1000)
        color: root.fg; opacity: 0.7
        font.family: root.fontFamily; font.pixelSize: root.captionSize
      }
    }
  }
}

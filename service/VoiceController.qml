import QtQuick
import Quickshell
import Quickshell.Io

// Audio device enumeration, 3-second loopback test, and voice-note recording.
Item {
  id: root
  property string helperPath: ""
  property string voiceInput: ""
  property string voiceOutput: ""

  property var audioInputs: []     // [{ value: node name, label: description }]
  property var audioOutputs: []
  property string audioTest: ""    // "" | "recording" | "playing"
  property int audioTestLeft: 0

  property bool recording: false
  property string recordingRoom: ""
  property int recordSeconds: 0
  property string recordPath: ""
  property bool recordSend: false
  readonly property int recordLimit: 5 * 60

  signal logged(string message)
  signal voiceReady(string roomId, string path)

  function refreshAudioDevices() { if (!deviceList.running) deviceList.running = true }

  Process {
    id: deviceList
    property string out: ""
    command: ["/usr/bin/python3", "-I", root.helperPath, "audio"]
    stdout: SplitParser { splitMarker: ""; onRead: function(d) { if (deviceList.out.length < 262144) deviceList.out += d } }
    onStarted: out = ""
    onExited: function(code) {
      if (code !== 0) return
      var r = null
      try { r = JSON.parse(deviceList.out) } catch (e) { root.logged("audio devices: " + e); return }
      root.audioInputs = Array.isArray(r.inputs) ? r.inputs : []
      root.audioOutputs = Array.isArray(r.outputs) ? r.outputs : []
    }
  }

  function testAudio() {
    if (root.recording || root.audioTest !== "") return
    root.recordPath = ""
    tempProc.after = "test"
    tempProc.running = true
  }

  Process {
    id: tempProc
    property string after: ""
    property string out: ""
    command: ["/usr/bin/python3", "-I", root.helperPath, "tempfile", ".wav"]
    stdout: SplitParser { splitMarker: ""; onRead: function(d) { if (tempProc.out.length < 4096) tempProc.out += d } }
    onStarted: out = ""
    onExited: function(code) {
      var p = ""
      try { p = String(JSON.parse(tempProc.out).path || "") } catch (e) { p = "" }
      if (p === "") { root.logged("no temp file for the recording"); root.audioTest = ""; root.recording = false; return }
      root.recordPath = p
      if (tempProc.after === "test") root.startTestRecording(); else root.startVoiceRecording()
    }
  }

  function startTestRecording() {
    var cmd = ["/usr/bin/pw-record", "--format=s16", "--rate=48000", "--channels=1"]
    if (root.voiceInput !== "") cmd.push("--target=" + root.voiceInput)
    cmd.push(root.recordPath)
    testRecorder.command = cmd
    root.audioTest = "recording"
    root.audioTestLeft = 3
    testRecorder.running = true
  }

  Process {
    id: testRecorder
    onStarted: testTick.start()
    onExited: function() {
      testTick.stop()
      if (root.audioTest !== "recording") { root.audioTest = ""; return }
      root.audioTest = "playing"
      var cmd = ["/usr/bin/pw-play"]
      if (root.voiceOutput !== "") cmd.push("--target=" + root.voiceOutput)
      cmd.push(root.recordPath)
      testPlayer.command = cmd
      testPlayer.running = true
    }
  }

  Process {
    id: testPlayer
    onExited: function() { root.audioTest = ""; Quickshell.execDetached(["/usr/bin/rm", "-f", root.recordPath]) }
  }

  Timer {
    id: testTick
    interval: 1000
    repeat: true
    onTriggered: { root.audioTestLeft--; if (root.audioTestLeft <= 0) { testTick.stop(); testRecorder.signal(2) } }
  }

  function startRecording(roomId) {
    if (root.recording || !roomId || tempProc.running) return
    root.recording = true
    root.recordingRoom = roomId
    root.recordSeconds = 0
    root.recordSend = false
    root.recordPath = ""
    tempProc.after = "voice"
    tempProc.running = true
  }

  function startVoiceRecording() {
    var cmd = ["/usr/bin/pw-record", "--format=s16", "--rate=48000", "--channels=1"]
    if (root.voiceInput !== "") cmd.push("--target=" + root.voiceInput)
    cmd.push(root.recordPath)
    recorder.command = cmd
    recorder.running = true
  }

  function stopRecording(send) {
    if (!root.recording) return
    root.recordSend = send === true
    root.recording = false
    recorder.signal(2)
  }

  Process {
    id: recorder
    onExited: function() {
      recordTick.stop()
      var path = root.recordPath, room = root.recordingRoom, send = root.recordSend
      root.recording = false
      root.recordingRoom = ""
      root.recordPath = ""
      if (!send) { Quickshell.execDetached(["/usr/bin/rm", "-f", path]); return }
      root.voiceReady(room, path)
    }
    onStarted: recordTick.start()
  }

  Timer {
    id: recordTick
    interval: 1000
    repeat: true
    onTriggered: { root.recordSeconds++; if (root.recordSeconds >= root.recordLimit) root.stopRecording(true) }
  }
}

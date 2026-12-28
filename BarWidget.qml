import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

Panel {
  id: root
  moduleName: "dylan.ai-tuner"
  ipcTarget: "dylan.ai-tuner"

  // Every decision lives in the bundled CLI; this file is only the UI.
  readonly property string cli: decodeURIComponent(Qt.resolvedUrl("bin/ai-tuner").toString().replace("file://", ""))
  readonly property var rows: [
    { key: "priority", title: "WHAT MATTERS MOST", options: [
      { value: "fastest", label: "Fastest" }, { value: "balanced", label: "Balanced" }, { value: "smartest", label: "Smartest" }] },
    { key: "context", title: "HOW MUCH IT CAN READ AT ONCE", options: [
      { value: "200", label: "200K" }, { value: "256", label: "256K" }, { value: "500", label: "500K" }, { value: "1000", label: "1M" }] }
  ]

  readonly property color foreground: bar ? bar.foreground : Commons.Color.foreground
  readonly property string fontFamily: bar ? bar.fontFamily : Style.font.family

  property var data_: null
  property string error: ""
  property string working: ""
  property var queued: null
  property int cursor: 0

  readonly property var goals: data_ ? data_.goals : null
  readonly property var pick: data_ ? data_.pick : null
  readonly property var running: data_ ? data_.running : null
  readonly property bool loaded: data_ !== null && (running !== null || data_.other)
  readonly property bool current: running !== null && pick !== null && running.key === pick.key

  function run(args) {
    // A click during a background status check waits for it instead of being lost.
    if (proc.running) { if (args[0] !== "status") queued = args; return }
    working = args[0] === "apply" ? "Loading… this can take two minutes" : args[0] === "stop" ? "Stopping…" : ""
    if (args[0] !== "status") error = ""
    proc.quiet = args[0] === "status"
    proc.command = ["python3", cli].concat(args)
    proc.running = true
  }

  function setGoal(key, value) { if (working === "") run(["set", key + "=" + value]) }
  function toggleRoom() { if (goals) setGoal("room", goals.room === "on" ? "off" : "on") }
  function applyPick() { if (working === "" && data_ && !current) run(["apply"]) }

  function moveChoice(delta) {
    if (!goals || cursor > 1) return
    var row = rows[cursor]
    var i = row.options.findIndex(function(o) { return o.value === root.goals[row.key] }) + delta
    if (i >= 0 && i < row.options.length) setGoal(row.key, row.options[i].value)
  }

  onOpenedChanged: if (opened) run(["status"])
  Component.onCompleted: run(["status"])

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  Process {
    id: proc
    property bool quiet: true
    stdout: StdioCollector { id: out; waitForEnd: true }
    stderr: StdioCollector { id: err; waitForEnd: true }
    onExited: function(code) {
      root.working = ""
      if (code === 0) {
        try { root.data_ = JSON.parse(out.text) } catch (e) { root.error = "AI Tuner returned an unreadable answer." }
      } else {
        root.error = err.text.trim().split("\n").pop() || "AI Tuner stopped with code " + code
      }
      var next = root.queued
      root.queued = null
      if (next) root.run(next)
      else if (code !== 0 && !quiet) root.run(["status"])
    }
  }

  Timer { interval: root.opened ? 5000 : 60000; running: true; repeat: true; onTriggered: root.run(["status"]) }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "󰧑"
    dimmed: !root.loaded
    tooltipText: root.working !== "" ? root.working
      : root.running ? root.running.name + " is loaded"
      : root.loaded ? "Another AI model is loaded" : "No AI model loaded"
    onPressed: function(b) { root.toggle() }
  }

  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    focusTarget: keys
    contentWidth: panel.fittedContentWidth(Style.space(400))
    contentHeight: panel.fittedContentHeight(column.implicitHeight)

    PanelKeyCatcher {
      id: keys
      anchors.fill: parent
      onMoveRequested: function(dx, dy) {
        if (dy !== 0) root.cursor = Math.max(0, Math.min(4, root.cursor + dy))
        if (dx !== 0) root.moveChoice(dx)
      }
      onActivateRequested: {
        if (root.cursor === 2) root.toggleRoom()
        else if (root.cursor === 4) { if (root.loaded && root.working === "") root.run(["stop"]) }
        else root.applyPick()
      }
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }

      Column {
        id: column
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: Style.space(12)

        Repeater {
          model: root.rows

          Column {
            required property var modelData
            required property int index
            width: column.width
            spacing: Style.space(6)

            PanelSectionHeader { text: modelData.title; foreground: root.foreground; fontFamily: root.fontFamily }
            ButtonGroup {
              options: modelData.options
              value: root.goals ? root.goals[modelData.key] : ""
              cursorIndex: root.cursor === index ? modelData.options.findIndex(function(o) { return o.value === value }) : -1
              focusable: false
              foreground: root.foreground
              fontFamily: root.fontFamily
              fontSize: Style.font.bodySmall
              onChanged: function(v) { root.cursor = index; root.setGoal(modelData.key, v) }
            }
          }
        }

        Toggle {
          width: parent.width
          label: "Keep room for other apps"
          description: "Leaves about 8 GB of memory free, at some cost in speed"
          titleSize: Style.font.bodySmall
          checked: root.goals !== null && root.goals.room === "on"
          hasCursor: root.cursor === 2
          foreground: root.foreground
          fontFamily: root.fontFamily
          onClicked: { root.cursor = 2; root.toggleRoom() }
        }

        PanelSeparator { foreground: root.foreground }

        Column {
          visible: root.pick !== null
          width: parent.width
          spacing: Style.space(4)

          Label { text: root.pick ? root.pick.name : ""; font.pixelSize: Style.font.subtitle; font.bold: true }
          Label { width: parent.width; wrapMode: Text.Wrap; text: root.data_ ? root.data_.why : "" }
          Label {
            width: parent.width
            wrapMode: Text.Wrap
            opacity: 0.6
            text: root.pick ? "Writes code at " + root.pick.code + " and prose at " + root.pick.prose + " tokens a second. Reads a full "
              + Math.round(root.pick.ctx / 1024) + "K in about " + root.readTime(root.pick) + "." : ""
          }
        }

        Button {
          width: parent.width
          text: root.working !== "" ? root.working : root.current ? "Loaded" : root.loaded ? "Switch to this" : "Load this"
          enabled: root.working === "" && !root.current
          opacity: enabled ? 1 : 0.6
          hasCursor: root.cursor === 3
          fontSize: Style.font.bodySmall
          foreground: root.foreground
          fontFamily: root.fontFamily
          bordered: true
          onClicked: root.applyPick()
        }
        Button {
          visible: root.loaded && root.working === ""
          width: parent.width
          text: "Unload and free the graphics card"
          hasCursor: root.cursor === 4
          fontSize: Style.font.bodySmall
          foreground: root.foreground
          fontFamily: root.fontFamily
          onClicked: root.run(["stop"])
        }

        Label {
          visible: root.loaded
          width: parent.width
          wrapMode: Text.WrapAnywhere
          opacity: 0.6
          text: root.running ? "Now: " + root.running.name + "\n" + root.running.url : "Now: a model AI Tuner did not load"
        }
        Label {
          visible: root.error !== ""
          width: parent.width
          wrapMode: Text.WrapAtWordBoundaryOrAnywhere
          text: root.error
          color: Commons.Color.accent
        }
      }
    }
  }

  function readTime(setup) {
    var s = setup.ctx / setup.read
    return s < 90 ? Math.round(s / 5) * 5 + " seconds" : (s / 60).toFixed(s < 570 ? 1 : 0) + " minutes"
  }

  component Label: Text {
    textFormat: Text.PlainText
    color: root.foreground
    font.family: root.fontFamily
    font.pixelSize: Style.font.bodySmall
  }
}

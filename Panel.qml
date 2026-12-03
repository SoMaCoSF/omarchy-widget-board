// Ghost Catalog: SOM-DOC-11063 | somacomarchy.widgets | SoMaCoSF
import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import Quickshell
import Quickshell.Io
import qs.Commons

// Standalone panel for somacomarchy.widgets: the widget
// board in a window of its own.
//
// Seats, per the panel law: Board (the board itself — the
// same Content.qml the container hosts; one board, two
// hosts, no fork), State (identity, machinery seam, update
// standing, footprint, records, verdicts — and the
// Check / Update buttons of the fleet update contract,
// SOM-DOC-11016), Docs (this tree's shipped documents).
//
// Chrome: every button is the CHROME-SPEC's ChromeButton
// (SOM-DOC-11062) — this panel is that grammar's first
// full citizen; no stock QtQuick.Controls button appears
// anywhere in the tree. Every open receipts one record via
// bin/widgets-open (mirrored into imbuuid-mem when
// present). Seat and geometry persist through
// bin/widgets-state into this panel's own state dir; the
// shipped tree is never written.
Item {
  id: root

  property var settings: ({})
  property var shell: null
  property bool opened: false
  property string activeTab: "board"
  // The rig's view of the panel: the visible seat's name.
  readonly property string view: activeTab

  signal requestClose()

  readonly property string pluginDir: {
    var url = String(Qt.resolvedUrl("."))
    return url.replace(/^file:\/\//, "")
  }
  readonly property var boardProbe: boardContent.boardProbe
  readonly property var updateInfo: boardProbe
    ? boardProbe.update : null
  readonly property bool updateAvailable: !!updateInfo
    && updateInfo.state === "available"

  function open(payload) {
    opened = true
    receiptProc.running = true
    boardContent.refresh()
    var seat = settings.activeTab || "board"
    if (payload) {
      try {
        var data = JSON.parse(payload)
        if (data && data.tab) seat = String(data.tab)
      } catch (e) {}
    }
    showSeat(seat)
  }

  function showSeat(name) {
    var seat = String(name || "board")
    if (seat === "content") seat = "board"
    if (seat !== "board" && seat !== "state"
        && seat !== "docs") seat = "board"
    activeTab = seat
    if (seat === "state") stateProc.refresh()
    if (seat === "docs") docsProc.refresh()
    saveSetting("activeTab", seat)
  }

  // -- settings persistence (bin/widgets-state set) ------
  property var _pendingSave: null
  function saveSetting(key, value) {
    _pendingSave = [key, String(value)]
    saveTimer.restart()
  }
  Timer {
    id: saveTimer
    interval: 350
    onTriggered: {
      if (root._pendingSave && !saveProc.running) {
        saveProc.command = [root.pluginDir + "bin/widgets-state",
          "set", root._pendingSave[0], root._pendingSave[1]]
        root._pendingSave = null
        saveProc.running = true
      }
    }
  }
  Process { id: saveProc; running: false }
  Process {
    id: receiptProc
    running: false
    command: [root.pluginDir + "bin/widgets-open"]
  }

  // Panel keybindings (SOM-DOC-11058 grammar; the declared
  // map is chat-surface.json's container.keys, mirrored in
  // the fleet keybindings registry): Alt+<n> seats in
  // declared order, Ctrl+R refresh (Board), Ctrl+U check /
  // Ctrl+Shift+U update (State).
  Shortcut {
    sequences: ["Alt+1"]
    enabled: root.opened
    onActivated: root.showSeat("board")
  }
  Shortcut {
    sequences: ["Alt+2"]
    enabled: root.opened
    onActivated: root.showSeat("state")
  }
  Shortcut {
    sequences: ["Alt+3"]
    enabled: root.opened
    onActivated: root.showSeat("docs")
  }
  Shortcut {
    sequences: ["Ctrl+R"]
    enabled: root.opened && root.activeTab === "board"
    onActivated: boardContent.refresh()
  }
  Shortcut {
    sequences: ["Ctrl+U"]
    enabled: root.opened && root.activeTab === "state"
    onActivated: checkProc.run()
  }
  Shortcut {
    sequences: ["Ctrl+Shift+U"]
    enabled: root.opened && root.activeTab === "state"
    onActivated: updateProc.run()
  }

  FloatingWindow {
    id: win
    visible: root.opened
    title: "Widgets"
    color: Color.popups.background
    implicitWidth: Math.min(1120, Screen.width - 40)
    implicitHeight: Math.min(760, Screen.height - 40)

    onVisibleChanged: if (!visible && root.opened) {
      root.opened = false
      root.requestClose()
    }

    ColumnLayout {
      anchors.fill: parent
      anchors.margins: 12
      spacing: 10

      // Header: hex mark, title, identity line, seats,
      // update, close — ChromeButtons only.
      RowLayout {
        Layout.fillWidth: true
        spacing: 8

        Canvas {
          width: 22
          height: 22
          Layout.preferredWidth: 22
          Layout.preferredHeight: 22
          onPaint: {
            var ctx = getContext("2d")
            ctx.reset()
            var cx = width / 2, cy = height / 2
            var r = Math.min(width, height) / 2 - 1
            ctx.beginPath()
            for (var i = 0; i < 6; i++) {
              var a = Math.PI / 3 * i - Math.PI / 2
              var x = cx + r * Math.cos(a)
              var y = cy + r * Math.sin(a)
              if (i === 0) ctx.moveTo(x, y)
              else ctx.lineTo(x, y)
            }
            ctx.closePath()
            ctx.lineWidth = 2
            ctx.strokeStyle = "#C9A227"
            ctx.stroke()
          }
        }

        Text {
          text: "Widgets"
          color: Color.foreground
          font.pixelSize: Style.font.body + 2
          font.bold: true
        }

        Text {
          Layout.fillWidth: true
          text: "somacomarchy.widgets "
            + (root.boardProbe
               ? String(root.boardProbe.plugin.version || "")
               : "")
            + (root.updateAvailable
               ? " · update available" : "")
          color: root.updateAvailable ? Color.accent
            : Qt.darker(Color.foreground, 1.6)
          font.pixelSize: Style.font.caption
          elide: Text.ElideRight
        }

        ChromeButton {
          label: "Board"
          active: root.activeTab === "board"
          onClicked: root.showSeat("board")
        }
        ChromeButton {
          label: "State"
          active: root.activeTab === "state"
          onClicked: root.showSeat("state")
        }
        ChromeButton {
          label: "Docs"
          active: root.activeTab === "docs"
          onClicked: root.showSeat("docs")
        }
        ChromeButton {
          label: "Update"
          ticked: root.updateAvailable
          active: root.updateAvailable
          onClicked: root.showSeat("state")
        }
        ChromeButton {
          label: "Close"
          onClicked: { root.opened = false; root.requestClose() }
        }
      }

      // Board seat: the board itself.
      Content {
        id: boardContent
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: root.activeTab === "board"
        hostOpened: root.opened
      }

      // State seat.
      ColumnLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: root.activeTab === "state"
        spacing: 8

        RowLayout {
          Layout.fillWidth: true
          spacing: 8

          Text {
            Layout.fillWidth: true
            text: stateProc.error !== "" ? stateProc.error
              : "state from bytes — bin/widgets-state"
            color: stateProc.error !== ""
              ? Color.urgent
              : Qt.darker(Color.foreground, 1.6)
            font.pixelSize: Style.font.caption
            elide: Text.ElideRight
          }
          ChromeButton {
            label: "Check"
            onClicked: checkProc.run()
          }
          ChromeButton {
            label: "Update"
            ticked: root.updateAvailable
            active: root.updateAvailable
            onClicked: updateProc.run()
          }
        }

        TextEdit {
          Layout.fillWidth: true
          Layout.fillHeight: true
          text: stateProc.text
          readOnly: true
          selectByMouse: true
          wrapMode: TextEdit.Wrap
          font.pixelSize: Style.font.body
          color: Color.foreground
        }

        TextEdit {
          Layout.fillWidth: true
          Layout.preferredHeight: 110
          visible: updateOut.text !== ""
          text: updateOut.text
          readOnly: true
          selectByMouse: true
          wrapMode: TextEdit.Wrap
          font.pixelSize: Style.font.caption
          color: Qt.darker(Color.foreground, 1.3)
        }
      }

      // Docs seat.
      ColumnLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: root.activeTab === "docs"
        spacing: 8

        Flow {
          Layout.fillWidth: true
          spacing: 6

          Repeater {
            model: docsProc.docs
            delegate: ChromeButton {
              label: String(modelData.name || "")
              active: docsProc.current === modelData.name
              onClicked: docsProc.read(String(modelData.name))
            }
          }
        }

        TextEdit {
          Layout.fillWidth: true
          Layout.fillHeight: true
          text: docsProc.error !== "" ? docsProc.error
            : docsProc.text
          readOnly: true
          selectByMouse: true
          wrapMode: TextEdit.Wrap
          font.pixelSize: Style.font.body
          color: Color.foreground
        }
      }
    }
  }

  // -- State seat machinery --------------------------------
  QtObject {
    id: stateProc
    property var blocks: null
    property string error: ""
    property string text: ""

    function refresh() {
      if (!stateRun.running) stateRun.running = true
    }
    function apply(output) {
      var parsed = null
      try { parsed = JSON.parse(String(output || "")) }
      catch (e) { parsed = null }
      if (!parsed) {
        error = "widgets-state returned no readable blocks"
        text = ""
        return
      }
      blocks = parsed
      error = ""
      var lines = []
      var p = parsed.plugin || {}
      lines.push("plugin   " + String(p.id || "")
        + " " + String(p.version || ""))
      lines.push("repo     " + String(p.repo || ""))
      var m = parsed.machinery || {}
      lines.push("machinery " + String(m.state || "")
        + (m.path ? " — " + String(m.path)
                  : " — " + String(m.reason || "")))
      var u = parsed.update
      if (u) {
        var comp = u.components && u.components.length
          ? u.components[0] : {}
        lines.push("update   " + String(u.state || "")
          + " — installed "
          + String(comp.current ? comp.current.version : "?")
          + ", published "
          + String(comp.upstream ? comp.upstream.version : "?")
          + (comp.reason ? " (" + String(comp.reason) + ")"
                         : ""))
      } else {
        lines.push("update   not checked yet — Check runs "
          + "bin/widgets-update-check")
      }
      var f = parsed.footprint || {}
      lines.push("footprint " + String(f.files || 0)
        + " files, " + String(f.bytes || 0) + " bytes")
      lines.push("tree     " + String(f.tree || ""))
      lines.push("state    " + String(f.stateDir || ""))
      var r = parsed.records || {}
      lines.push("records  " + String(r.count || 0)
        + " in this panel's log · imbuuid-mem "
        + (parsed.mem && parsed.mem.present
           ? "present" : "absent"))
      var recent = r.recent || []
      for (var i = 0; i < recent.length; i++)
        lines.push("  " + String(recent[i].ts || "") + "  "
          + String(recent[i].act || "") + " — "
          + String(recent[i].summary || ""))
      var v = parsed.verdicts || []
      if (v.length) {
        lines.push("verdicts")
        for (var j = 0; j < v.length; j++)
          lines.push("  " + String(v[j].ts || "") + "  "
            + String(v[j].line || ""))
      }
      text = lines.join("\n")
    }
  }
  Process {
    id: stateRun
    running: false
    command: [root.pluginDir + "bin/widgets-state"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: stateProc.apply(text)
    }
  }

  // -- Update machinery ------------------------------------
  QtObject {
    id: updateOut
    property string text: ""
  }
  QtObject {
    id: checkProc
    function run() {
      if (!checkRun.running) {
        updateOut.text = "check: running "
          + "bin/widgets-update-check …"
        checkRun.running = true
      }
    }
  }
  Process {
    id: checkRun
    running: false
    command: [root.pluginDir + "bin/widgets-update-check"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        updateOut.text = "check:\n" + String(text || "")
        boardContent.refresh()
        stateProc.refresh()
      }
    }
  }
  QtObject {
    id: updateProc
    function run() {
      if (!updateRun.running) {
        updateOut.text = "update: running bin/widgets-update …"
        updateRun.running = true
      }
    }
  }
  Process {
    id: updateRun
    running: false
    command: [root.pluginDir + "bin/widgets-update"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        updateOut.text = "update:\n" + String(text || "")
        boardContent.refresh()
        stateProc.refresh()
      }
    }
  }

  // -- Docs seat machinery ---------------------------------
  QtObject {
    id: docsProc
    property var docs: []
    property string current: ""
    property string text: ""
    property string error: ""

    function refresh() {
      if (!docsListRun.running) docsListRun.running = true
    }
    function read(name) {
      current = name
      docsReadRun.command = [root.pluginDir + "bin/widgets-docs",
        name]
      if (!docsReadRun.running) docsReadRun.running = true
    }
    function applyList(output) {
      var parsed = null
      try { parsed = JSON.parse(String(output || "")) }
      catch (e) { parsed = null }
      if (!parsed || !parsed.docs) {
        error = "widgets-docs returned no document list"
        return
      }
      error = ""
      docs = parsed.docs
      if (current === "" && docs.length)
        read(String(docs[0].name))
    }
    function applyRead(output) {
      var parsed = null
      try { parsed = JSON.parse(String(output || "")) }
      catch (e) { parsed = null }
      if (!parsed) {
        error = "widgets-docs returned nothing readable"
        return
      }
      if (parsed.error) { error = String(parsed.error); return }
      error = ""
      text = String(parsed.text || "")
    }
  }
  Process {
    id: docsListRun
    running: false
    command: [root.pluginDir + "bin/widgets-docs"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: docsProc.applyList(text)
    }
  }
  Process {
    id: docsReadRun
    running: false
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: docsProc.applyRead(text)
    }
  }
}

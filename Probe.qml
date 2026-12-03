// Ghost Catalog: SOM-DOC-11063 | somacomarchy.widgets | SoMaCoSF
import QtQuick
import Quickshell.Io

// Shared state probe for somacomarchy.widgets.
//
// Runs bin/widgets-probe on an interval and parses its single
// JSON object: this plugin's identity and update standing,
// the machinery seam's state (the container's containerlib,
// found or stated absent), the board's sections with every
// card resolved, this panel's records, and imbuuid-mem's
// presence. The QML never invents state — a field the probe
// could not read stays null and the surface says so; a card
// the machinery could not resolve carries its grade and its
// state word on its face.
Item {
  id: root
  visible: false

  property int intervalSec: 60

  // Parsed probe output; null until the first probe lands.
  property var status: null
  property string error: ""

  readonly property string pluginDir: {
    var url = String(Qt.resolvedUrl("."))
    return url.replace(/^file:\/\//, "")
  }
  readonly property string probePath: pluginDir + "bin/widgets-probe"

  Process {
    id: probeProcess
    running: false
    command: [root.probePath]

    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.apply(text)
    }
  }

  Timer {
    interval: Math.max(15, root.intervalSec) * 1000
    running: true
    repeat: true
    onTriggered: root.refresh()
  }

  Component.onCompleted: refresh()

  function refresh() {
    if (!probeProcess.running) probeProcess.running = true
  }

  function apply(output) {
    var parsed = null
    try {
      parsed = JSON.parse(String(output || ""))
    } catch (e) {
      parsed = null
    }
    if (!parsed || typeof parsed !== "object") {
      root.error = "probe returned no readable status"
      root.status = null
      return
    }
    root.status = parsed
    root.error = ""
  }

  // Convenience views over the raw status.
  readonly property var plugin: status && status.plugin
    ? status.plugin : ({})
  readonly property var machinery: status && status.machinery
    ? status.machinery : null
  readonly property var board: status && status.board
    ? status.board : null
  readonly property var sections: board
    && Array.isArray(board.sections) ? board.sections : []
  readonly property var problems: board
    && Array.isArray(board.problems) ? board.problems : []
  readonly property var update: status && status.update
    ? status.update : null
  readonly property var settings: status && status.settings
    ? status.settings : null
  readonly property var records: status && status.records
    ? status.records : null
  readonly property var mem: status && status.mem
    ? status.mem : null

  // Every resolved reading by id, across sections — the map
  // the center superset hands file widgets (readings ride
  // whole: value and grade together, never the value alone).
  readonly property var readingsById: {
    var map = {}
    for (var i = 0; i < sections.length; i++) {
      var cards = sections[i].cards || []
      for (var j = 0; j < cards.length; j++) {
        var c = cards[j]
        if (c && c.id && c.form !== "file") map[c.id] = c
      }
    }
    return map
  }
}

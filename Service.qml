// Ghost Catalog: SOM-DOC-11063 | somacomarchy.widgets | SoMaCoSF
import QtQuick

// somacomarchy.widgets service: the headless owner of the
// board probe.
//
// Mounted at startup (manifest keepLoaded: true). It keeps
// the probe warm so the panel opens on the board's current
// readings. It owns no lifecycle of its own: the service
// never installs, updates, or heals anything on its own —
// those acts live in the panel, on the operator's tap.
Item {
  id: root
  visible: false

  property var settings: ({})

  Probe {
    id: probe
    intervalSec: 60
  }

  // State mirrors, for anything the host lets look this service up.
  readonly property var status: probe.status
  readonly property var board: probe.board

  function refresh() {
    probe.refresh()
  }
}

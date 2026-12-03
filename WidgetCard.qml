// Ghost Catalog: SOM-DOC-11063 | somacomarchy.widgets | SoMaCoSF
import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import Quickshell.Widgets
import qs.Commons

// One single-file widget, FULLY rendered at card size —
// the card host the container's header strip could not be
// (SOM-DOC-11054 §11 W10–W14; the strip renders the file's
// face only, its item living in an invisible slot — here
// the item itself is the card's content).
//
// The loading mechanism mirrors the upstream cards and the
// container's WidgetFile: the file is read as TEXT and
// built with Qt.createQmlObject under this card, whose
// `center` property is the panel's shared center object —
// the widget resolves the bare identifier `center` from
// its host chain exactly as it does on the desk and in the
// notification center, and saving the file reloads it.
//
// Fail-on-the-card (W13): a load error, a non-Item root,
// or a faceless root (neither title nor detail — the one
// rule both of our hosts keep) renders its error text on
// this card. Siblings are unaffected; nothing fails
// silently and nothing blanks.
ClippingRectangle {
  id: root

  // Set by the board: the probe-resolved file row
  // {id, form, file, path, url, owner, missing}.
  property var fileRow: null
  // The panel's shared center object, assigned before the
  // widget is created; the widget resolves the bare
  // identifier `center` through this card.
  property var center: null

  property var widget: null
  property string errorText: ""
  readonly property bool loaded: widget !== null
    && errorText === ""
  readonly property bool opens: loaded
    && typeof widget.titleClicked === "function"
  readonly property string stateWord: !fileRow ? ""
    : fileRow.missing ? "missing"
    : errorText !== "" ? "error"
    : loaded ? "loaded" : "loading"

  // Face-only widgets (implicitHeight 0 — the fleet-state
  // shape: the face IS the content) render their title /
  // detail as the card's content, as the upstream cards do;
  // content widgets drive the height by implicitHeight.
  readonly property real contentHeight: widget
    ? Math.max(widget.implicitHeight, 0)
    : (errorText !== "" ? 30 : 0)
  readonly property bool faceOnly: loaded
    && widget.implicitHeight <= 0

  width: 264
  height: 39 + (faceOnly ? 34 : contentHeight)
  radius: 10
  color: Qt.lighter(Color.popups.background, 1.35)
  border.width: 1
  border.color: "#2b3033"

  FileView {
    id: source
    path: root.fileRow ? String(root.fileRow.path || "") : ""
    watchChanges: true
    blockAllReads: true
    printErrors: false
    onFileChanged: settle.restart()
    onLoaded: root.load()
    onLoadFailed: {
      root.errorText = "widget file not found: "
        + (root.fileRow ? String(root.fileRow.path || "") : "")
    }
  }
  Timer {
    id: settle
    interval: 150
    onTriggered: { source.reload(); root.load() }
  }

  function load() {
    var old = widget
    widget = null
    errorText = ""
    if (old) old.destroy()
    if (!root.fileRow || root.fileRow.missing) {
      if (root.fileRow && root.fileRow.missing)
        errorText = "widget file not found: "
          + String(root.fileRow.path || "")
      return
    }
    var text = ""
    try { text = source.text() } catch (e) { text = "" }
    if (text === "") {
      errorText = "widget file not found: "
        + String(root.fileRow.path || "")
      return
    }
    var made = null
    try {
      made = Qt.createQmlObject(text, slot,
                                String(root.fileRow.url || ""))
    } catch (failure) {
      var all = failure.qmlErrors || []
      errorText = all.length === 0 ? String(failure)
        : all.map(function (one) {
            return "line " + one.lineNumber + ": "
              + one.message
          }).join("\n")
      return
    }
    if (!(made instanceof Item)) {
      errorText = "a widget has to be an Item"
      made.destroy()
      return
    }
    if (made.title === undefined
        && made.detail === undefined) {
      errorText = "the root Item carries neither title "
        + "nor detail — not the widget contract"
      made.destroy()
      return
    }
    made.width = Qt.binding(function () { return slot.width })
    made.height = Qt.binding(function () {
      return Math.max(made.implicitHeight, 0)
    })
    widget = made
  }

  ColumnLayout {
    anchors.fill: parent
    anchors.margins: 10
    spacing: 4

    RowLayout {
      Layout.fillWidth: true
      spacing: 6

      Text {
        Layout.fillWidth: true
        text: root.fileRow ? String(root.fileRow.id || "")
          : ""
        color: Qt.darker(Color.foreground, 1.6)
        font.pixelSize: Style.font.caption
        elide: Text.ElideRight
      }
      Text {
        text: root.stateWord
        color: root.stateWord === "loaded"
          ? Color.foreground
          : root.stateWord === "error" ? Color.urgent
          : Qt.darker(Color.foreground, 1.9)
        font.pixelSize: Style.font.caption
        font.bold: true
      }
    }

    // The widget itself: parented here, visible, sized to
    // the card's inner width; its implicitHeight is the
    // slot's height, so the card grows to the widget.
    Item {
      id: slot
      Layout.fillWidth: true
      Layout.preferredHeight: root.contentHeight
      visible: root.errorText === "" && !root.faceOnly

      MouseArea {
        anchors.fill: parent
        enabled: root.opens
        cursorShape: root.opens ? Qt.PointingHandCursor
          : Qt.ArrowCursor
        onClicked: if (root.widget) root.widget.titleClicked()
      }
    }

    // The face, for a face-only widget: title over detail,
    // the contract's two lines as the card's content.
    Item {
      Layout.fillWidth: true
      Layout.preferredHeight: faceCol.implicitHeight
      visible: root.faceOnly

      ColumnLayout {
        id: faceCol
        anchors.fill: parent
        spacing: 2

        TextEdit {
          Layout.fillWidth: true
          text: root.loaded
            && root.widget.title !== undefined
            ? String(root.widget.title) : ""
          readOnly: true
          selectByMouse: true
          wrapMode: TextEdit.Wrap
          font.bold: true
          font.pixelSize: Style.font.body
          color: Color.foreground
        }
        TextEdit {
          Layout.fillWidth: true
          text: root.loaded
            && root.widget.detail !== undefined
            ? String(root.widget.detail) : ""
          readOnly: true
          selectByMouse: true
          wrapMode: TextEdit.Wrap
          font.pixelSize: Style.font.caption
          color: Qt.darker(Color.foreground, 1.6)
        }
      }

      MouseArea {
        anchors.fill: parent
        enabled: root.opens
        cursorShape: root.opens ? Qt.PointingHandCursor
          : Qt.ArrowCursor
        onClicked: if (root.widget) root.widget.titleClicked()
      }
    }

    // The failure, on the card's own face (W13).
    TextEdit {
      Layout.fillWidth: true
      visible: root.errorText !== ""
      text: root.errorText
      readOnly: true
      selectByMouse: true
      wrapMode: TextEdit.Wrap
      font.pixelSize: Style.font.caption
      color: Color.urgent
    }
  }
}

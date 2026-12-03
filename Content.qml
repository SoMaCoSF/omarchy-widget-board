// Ghost Catalog: SOM-DOC-11063 | somacomarchy.widgets | SoMaCoSF
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Commons

// The widget board (SOM-DOC-11063): sections of widget
// CARDS — Fleet / Surfaces / Ambient — hosting both of the
// fleet's widget forms at card size. Declared widgets
// render as reading cards (Card.qml: value, gloss and
// grade on the face, series as a card-size sparkline);
// single-file widgets render FULLY (WidgetCard.qml: the
// item itself is the card's content — the host the
// container's header strip could not be, SOM-DOC-11054
// §11).
//
// Every reading resolves through the CONTAINER's probe
// machinery: bin/widgets-probe imports containerlib from
// the container plugin's tree and runs this tree's
// board.json through its resolver — the same source
// grammar, the same grades, no new data channels. When the
// machinery is absent the board still renders: the seam's
// absence is stated on the board and every declared card
// grades unknown with the reason on its face.
//
// Layout discipline from birth (the container header's
// over-subscription disease is the anti-pattern): cards
// sit in a QtQuick Flow per section — the maintained
// layout primitive that wraps — inside one vertical
// Flickable. Cards are fixed-width; the flow wraps them
// at whatever width the host gives, and the board scrolls
// internally. Nothing in this file can push content past
// the host's width at any width >= 1024.
//
// This component is windowless on purpose: the standalone
// panel hosts it as its Board seat, and the container
// hosts the same file as content (chat-surface.json) —
// one board, two hosts, no fork.
Item {
  id: root

  // The container hands hosted content this context
  // (SOM-DOC-11054 §3); standalone it stays null and the
  // board says nothing about a host.
  property var containerContext: null
  // The host's visibility, for the center superset's
  // `opened` (poll only while seen): the standalone panel
  // binds it to its window; the container's content is
  // seen exactly when displayed, so the default holds.
  property bool hostOpened: true

  Probe {
    id: probe
    intervalSec: 60
  }

  // The board's probe, exposed for a hosting panel's
  // header (identity line, update tick).
  readonly property var boardProbe: probe

  function refresh() { probe.refresh() }

  // THE CENTER (the container's superset shape,
  // SOM-DOC-11054 §11 W11/W12 — same names, same meanings,
  // so a file written for any of the three hosts renders
  // here unchanged): the portable subset opened /
  // foreground / accent / fontFamily / textFamily /
  // openUrl, the notification-center extras carrying /
  // close() stubbed (this host has no per-widget
  // dismissal), and ours additive: surface, sessionUuid,
  // readings (the board's readings by id, each whole —
  // value and grade together).
  property QtObject widgetCenter: QtObject {
    readonly property color foreground: Color.foreground
    readonly property color accent: Color.accent
    readonly property string fontFamily: Style.font.family
      ? String(Style.font.family) : "DejaVu Sans"
    readonly property string textFamily: "Liberation Sans"
    readonly property bool opened: root.hostOpened
    function openUrl(url) {
      if (/^https?:\/\//i.test(String(url)))
        Qt.openUrlExternally(url)
    }
    property bool carrying: false
    function close() {}
    readonly property var surface: root.containerContext
      ? {"panelId": "somacomarchy.widgets",
         "surface": String(
           root.containerContext.surface || "widgets"),
         "displayName": "Widgets"}
      : null
    readonly property string sessionUuid: root.containerContext
      ? String(root.containerContext.sessionUuid || "") : ""
    readonly property var readings: probe.readingsById
  }

  Flickable {
    anchors.fill: parent
    contentWidth: width
    contentHeight: boardCol.implicitHeight
    clip: true
    flickableDirection: Flickable.VerticalFlick

    ColumnLayout {
      id: boardCol
      width: parent.width
      spacing: 14

      // Hosted line: only when a host is actually present.
      Text {
        Layout.fillWidth: true
        visible: root.containerContext !== null
        text: "hosted by the container — surface "
          + (root.containerContext
             ? String(root.containerContext.surface || "")
             : "")
          + (root.containerContext
             && root.containerContext.sessionUuid
             ? " · session "
               + String(root.containerContext.sessionUuid)
                   .slice(0, 8)
             : "")
        color: Qt.darker(Color.foreground, 1.7)
        font.pixelSize: Style.font.caption
        elide: Text.ElideRight
      }

      // The machinery seam, stated on the board when the
      // container's machinery could not be reached: the
      // cards below grade unknown for exactly this reason.
      TextEdit {
        Layout.fillWidth: true
        visible: probe.machinery !== null
          && probe.machinery.state !== "found"
        text: probe.machinery
          ? "the container's widget machinery is absent — "
            + String(probe.machinery.reason || "")
          : ""
        readOnly: true
        selectByMouse: true
        wrapMode: TextEdit.Wrap
        font.pixelSize: Style.font.caption
        color: Color.urgent
      }

      Text {
        Layout.fillWidth: true
        visible: probe.error !== ""
        text: probe.error
        color: Color.urgent
        font.pixelSize: Style.font.caption
        wrapMode: Text.Wrap
      }

      Repeater {
        model: probe.sections

        delegate: ColumnLayout {
          Layout.fillWidth: true
          spacing: 8

          RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
              text: String(modelData.title || modelData.id
                           || "").toUpperCase()
              color: Color.foreground
              font.pixelSize: Style.font.body
              font.bold: true
            }
            Rectangle {
              Layout.fillWidth: true
              Layout.preferredHeight: 1
              color: "#2b3033"
            }
            Text {
              text: (modelData.cards
                     ? modelData.cards.length : 0) + " cards"
              color: Qt.darker(Color.foreground, 1.8)
              font.pixelSize: Style.font.caption
            }
          }

          // THE WRAP: QtQuick's Flow — cards take the
          // width they are given and wrap; the board
          // scrolls. No row in this board can overflow.
          Flow {
            Layout.fillWidth: true
            Layout.preferredHeight: implicitHeight
            spacing: 10

            Repeater {
              model: modelData.cards || []

              delegate: Item {
                width: 264
                height: readingCard.visible
                  ? readingCard.height : fileCard.height

                Card {
                  id: readingCard
                  visible: modelData.form !== "file"
                  reading: modelData
                }
                WidgetCard {
                  id: fileCard
                  visible: modelData.form === "file"
                  fileRow: modelData.form === "file"
                    ? modelData : null
                  center: root.widgetCenter
                }
              }
            }
          }
        }
      }

      // Declaration problems, stated on the board (never a
      // silent blank card).
      TextEdit {
        Layout.fillWidth: true
        visible: probe.problems.length > 0
        text: probe.problems.join("\n")
        readOnly: true
        selectByMouse: true
        wrapMode: TextEdit.Wrap
        font.pixelSize: Style.font.caption
        color: Color.urgent
      }

      Text {
        Layout.fillWidth: true
        text: "board: board.json in this tree, resolved "
          + "through the container's widget machinery"
          + (probe.machinery
               && probe.machinery.state === "found"
             ? "" : " (machinery absent — readings unknown)")
          + " · records " + (probe.records
             ? probe.records.count : 0)
          + " · imbuuid-mem "
          + (probe.mem && probe.mem.present
             ? "present" : "absent")
        color: Qt.darker(Color.foreground, 1.9)
        font.pixelSize: Style.font.caption
        elide: Text.ElideRight
      }
    }
  }
}

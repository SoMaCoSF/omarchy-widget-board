// Ghost Catalog: SOM-DOC-11063 | somacomarchy.widgets | SoMaCoSF
import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.Commons

// One DECLARED widget as a board card (SOM-DOC-11054 §11
// readings, at card size): gloss and grade on the face, the
// reading's value large, and the type's own evidence under
// it — a series draws its sparkline, a tally lists its
// legs, a state shows its face text. A non-ok grade's text
// is already the grade's state word (the probe resolved it
// so, W5): the card renders the text it was given and never
// invents a number.
//
// The card's shell is Quickshell.Widgets' ClippingRectangle
// — the maintained module's card primitive (radius-correct
// clipping of everything inside), not a hand-rolled
// Rectangle with clip wished on.
ClippingRectangle {
  id: root

  // One resolved reading row from the probe:
  // {id, type, gloss, source, grade, text, short?, points?,
  //  legs?, problem?}
  property var reading: null

  readonly property string grade: reading
    ? String(reading.grade || "unknown") : "unknown"
  readonly property color gradeColor: grade === "ok"
    ? Color.foreground
    : grade === "stale" ? Color.accent
    : grade === "absent" ? Qt.darker(Color.foreground, 1.9)
    : Color.urgent

  width: 264
  height: 132
  radius: 10
  color: Qt.lighter(Color.popups.background, 1.35)
  border.width: 1
  border.color: "#2b3033"

  ColumnLayout {
    anchors.fill: parent
    anchors.margins: 10
    spacing: 4

    RowLayout {
      Layout.fillWidth: true
      spacing: 6

      Text {
        Layout.fillWidth: true
        text: root.reading ? String(root.reading.gloss || "")
          : ""
        color: Qt.darker(Color.foreground, 1.6)
        font.pixelSize: Style.font.caption
        elide: Text.ElideRight
      }
      Text {
        text: root.grade
        color: root.gradeColor
        font.pixelSize: Style.font.caption
        font.bold: true
      }
    }

    Text {
      Layout.fillWidth: true
      text: root.reading
        ? (root.reading.type === "state" && root.reading.short
           ? String(root.reading.short)
           : String(root.reading.text || ""))
        : ""
      color: root.gradeColor
      font.pixelSize: 20
      font.bold: true
      elide: Text.ElideRight
    }

    // Series evidence: the line itself, card-size.
    Sparkline {
      Layout.fillWidth: true
      Layout.preferredHeight: 38
      visible: root.reading && root.reading.type === "series"
      points: root.reading && root.reading.points
        ? root.reading.points : []
      stroke: root.gradeColor
    }

    // Tally evidence: each leg with its own state.
    ColumnLayout {
      Layout.fillWidth: true
      spacing: 1
      visible: root.reading && root.reading.type === "tally"

      Repeater {
        model: root.reading && root.reading.legs
          ? root.reading.legs : []
        delegate: Text {
          Layout.fillWidth: true
          text: String(modelData.name || "") + " — "
            + String(modelData.state || "")
          color: Qt.darker(Color.foreground, 1.4)
          font.pixelSize: Style.font.caption
          elide: Text.ElideRight
        }
      }
    }

    // State evidence: the full face text under the short
    // value, wrapped and elided by the card's clip.
    Text {
      Layout.fillWidth: true
      Layout.fillHeight: true
      visible: root.reading && root.reading.type === "state"
      text: root.reading ? String(root.reading.text || "") : ""
      color: Qt.darker(Color.foreground, 1.4)
      font.pixelSize: Style.font.caption
      wrapMode: Text.Wrap
      elide: Text.ElideRight
      verticalAlignment: Text.AlignTop
    }

    Item { Layout.fillHeight: true }

    Text {
      Layout.fillWidth: true
      text: root.reading ? String(root.reading.source || "")
        : ""
      color: Qt.darker(Color.foreground, 2.1)
      font.pixelSize: Style.font.caption - 1
      elide: Text.ElideRight
    }
  }
}

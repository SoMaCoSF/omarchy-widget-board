// ChromeButton — the container's own button (SOM-DOC-11062
// CB1-CB8). Hand-rolled: Rectangle + Text + MouseArea, no
// QtQuick.Controls, so no shell theme can restyle it. One
// component serves every verb, seat, row act and chip in the
// chrome. The hex tick at the left edge is the affordance:
// outline when idle, filled gold when the button is the
// live/active one — gold appears nowhere else on the button.
import QtQuick

Rectangle {
  id: root

  property string label: ""
  property string family: "DejaVu Sans Mono"
  property int fontPx: 11
  property bool active: false
  property bool ticked: true
  signal clicked()

  implicitHeight: Math.max(22, Math.round(fontPx * 2.1))
  implicitWidth: tick.implicitWidth + labelText.implicitWidth + 16
  radius: 3
  color: !enabled ? "#101317"
    : mouse.containsMouse ? "#1b1f24" : "#14171b"
  border.width: 1
  border.color: !enabled ? "#22262a"
    : active ? "#4a5058"
    : mouse.containsMouse ? "#3d4348" : "#2b3033"
  opacity: enabled ? 1.0 : 0.55

  Row {
    anchors.centerIn: parent
    spacing: 7

    Canvas {
      id: tick
      width: root.ticked ? 10 : 0
      height: 10
      anchors.verticalCenter: parent.verticalCenter
      visible: root.ticked
      onPaint: {
        var ctx = getContext("2d")
        ctx.reset()
        var cx = width / 2, cy = height / 2, r = 4.2
        ctx.beginPath()
        for (var i = 0; i < 6; i++) {
          var a = Math.PI / 3 * i - Math.PI / 2
          var x = cx + r * Math.cos(a), y = cy + r * Math.sin(a)
          if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y)
        }
        ctx.closePath()
        if (root.active && root.enabled) {
          ctx.fillStyle = "#C9A227"
          ctx.fill()
        } else {
          ctx.lineWidth = 1.2
          ctx.strokeStyle = root.enabled ? "#6d675a" : "#3a3e42"
          ctx.stroke()
        }
      }
    }

    Text {
      id: labelText
      text: root.label
      font.family: root.family
      font.pixelSize: root.fontPx
      color: !root.enabled ? "#5c574c"
        : root.active ? "#efe9d6" : "#d8d2c0"
      anchors.verticalCenter: parent.verticalCenter
    }
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    enabled: root.enabled
    cursorShape: root.enabled ? Qt.PointingHandCursor
      : Qt.ArrowCursor
    onClicked: root.clicked()
  }
}

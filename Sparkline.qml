// Ghost Catalog: SOM-DOC-11063 | somacomarchy.widgets | SoMaCoSF
import QtQuick

// A card-size sparkline over a series reading's points —
// the container strip's 46x14 line (SOM-DOC-11054 §11) at
// board scale: the same normalisation (max, floor 1), the
// same discipline (fewer than two points draws nothing —
// an empty series is a fact the card's text states, not a
// line the canvas invents).
Canvas {
  id: root

  property var points: []
  property color stroke: "#d8d2c0"
  property real lineWidth: 1.6

  onPointsChanged: requestPaint()
  onStrokeChanged: requestPaint()
  onWidthChanged: requestPaint()
  onHeightChanged: requestPaint()

  onPaint: {
    var ctx = getContext("2d")
    ctx.reset()
    var pts = root.points || []
    if (pts.length < 2 || width < 4 || height < 4) return
    var max = 1
    for (var i = 0; i < pts.length; i++)
      if (pts[i] > max) max = pts[i]
    ctx.beginPath()
    for (var j = 0; j < pts.length; j++) {
      var x = j * (width - 2) / (pts.length - 1) + 1
      var y = height - 2 - (pts[j] / max) * (height - 4)
      if (j === 0) ctx.moveTo(x, y)
      else ctx.lineTo(x, y)
    }
    ctx.lineWidth = root.lineWidth
    ctx.strokeStyle = root.stroke
    ctx.stroke()
  }
}

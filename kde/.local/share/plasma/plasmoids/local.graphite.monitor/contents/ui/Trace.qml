import QtQuick

Canvas {
    id: graph
    required property var samples
    required property color ink
    property int points: 61
    property int channel: 0
    property bool autoScale: false
    property bool compact: false
    antialiasing: true
    onSamplesChanged: if (visible) requestPaint()
    onVisibleChanged: if (visible) requestPaint()
    onPaint: {
        const c = getContext("2d")
        c.clearRect(0, 0, width, height)
        if (compact) {
            c.fillStyle = "#07ffffff"
            c.fillRect(0,0,width,height)
        }
        c.fillStyle = "#22ffffff"
        c.fillRect(0, height-1, width, 1)
        if (!samples || !samples.length) return
        const start = Math.max(0, samples.length-points)
        let top = 100
        if (autoScale) {
            top = 1024
            for (let k=start; k<samples.length; ++k) {
                const v=samples[k][channel]
                if (Number.isFinite(v)) top=Math.max(top,v*1.04)
            }
        }
        const dx = (width-2)/(points-1)
        const shade = Qt.rgba(ink.r,ink.g,ink.b,0.16)
        c.strokeStyle = ink
        c.fillStyle = shade
        c.lineWidth = compact ? 1.35 : 1.55
        c.lineJoin = "round"
        c.lineCap = "round"
        let first=-1, last=-1, lastY=0
        // Leave a gap for missing samples, including time spent suspended.
        for (let k=start; k<=samples.length; ++k) {
            const v = k<samples.length ? samples[k][channel] : null
            if (Number.isFinite(v)) {
                const x=width-1-(samples.length-1-k)*dx
                const y=height-2-(height-4)*Math.min(1, Math.max(0,v/top))
                if (first<0) {
                    c.beginPath()
                    first=x
                    c.moveTo(x,y)
                } else c.lineTo(x,y)
                last=x
                lastY=y
            } else if (first>=0) {
                if (last===first) c.lineTo(last-0.8,lastY)
                c.stroke()
                c.lineTo(last,height)
                c.lineTo(first,height)
                c.closePath()
                c.fill()
                first=-1
            }
        }
    }
}

import QtQuick

// A small graph of one channel of Stats.history.
Canvas {
    id: graph
    required property int channel
    required property color ink
    readonly property var samples: Stats.history
    property int points: 61
    property bool autoScale: false // Percentages don't need it.
    property bool compact: false
    onSamplesChanged: if (visible) requestPaint()
    onVisibleChanged: if (visible) requestPaint()
    onPaint: {
        const c = getContext("2d");
        c.clearRect(0, 0, width, height);
        if (compact) {
            c.fillStyle = "#07ffffff";
            c.fillRect(0, 0, width, height);
        }
        c.fillStyle = "#22ffffff";
        c.fillRect(0, height - 1, width, 1);

        const values = samples.slice(-points).map(s => s[channel] ?? null);
        const top = autoScale ? Math.max(1024, ...values.map(v => v * 1.04)) : 100;
        const step = (width - 2) / (points - 1);
        const x = i => width - 1 - (values.length - 1 - i) * step;
        const y = v => height - 2 - (height - 4) * Math.max(0, Math.min(1, v / top));
        c.strokeStyle = ink;
        c.fillStyle = Qt.rgba(ink.r, ink.g, ink.b, 0.16);
        c.lineWidth = compact ? 1.35 : 1.55;
        c.lineJoin = c.lineCap = "round";
        // One line for each run of readings, leaving gaps for missing ones.
        for (let i = 0; i < values.length; i++) {
            if (values[i] === null) continue;
            const first = i;
            c.beginPath();
            c.moveTo(x(i), y(values[i]));
            while (i + 1 < values.length && values[i + 1] !== null) { i++; c.lineTo(x(i), y(values[i])); }
            if (i === first) c.lineTo(x(i) - 0.8, y(values[i]));
            c.stroke();
            c.lineTo(x(i), height);
            c.lineTo(x(first), height);
            c.closePath();
            c.fill();
        }
    }
}

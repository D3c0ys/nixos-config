// Graph — a small line graph of one or two series (e.g. download and upload
// speed over the last minute), scaled to the biggest value shown.
// Depends on: config/Theme.qml.
// Used by:    modules/panel/SystemHealth.qml.
//
// Drawn with a Canvas: imperative drawing commands (moveTo/lineTo, like an
// HTML canvas) in `onPaint`. A Canvas only redraws when asked, so it's told
// to repaint when the data changes (once a second while visible), and costs
// nothing otherwise.
import QtQuick
import qs.config

Canvas {
    id: root

    property var series: []            // primary series, oldest first (drawn filled)
    property var secondary: []         // optional second series (line only)
    property int capacity: 60          // samples across the full width
    property color color: Theme.accent
    property color secondaryColor: Theme.fgDim

    // The largest value shown (at least 1, so an idle graph is a flat line).
    readonly property real peak: Math.max.apply(null, [1].concat(Array.from(series), Array.from(secondary)))

    onSeriesChanged: requestPaint()
    onSecondaryChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();

        // Baseline.
        ctx.strokeStyle = Theme.surface;
        ctx.lineWidth = 1;
        ctx.beginPath();
        ctx.moveTo(0, height - 0.5);
        ctx.lineTo(width, height - 0.5);
        ctx.stroke();

        // Newest sample at the right edge; older ones step left.
        const step = width / Math.max(1, capacity - 1);
        const xOf = (i, n) => width - (n - 1 - i) * step;
        const yOf = v => height - 1 - (v / peak) * (height - 2);

        const draw = (values, colour, filled) => {
            const n = values.length;
            if (n < 2)
                return;
            ctx.beginPath();
            ctx.moveTo(xOf(0, n), yOf(values[0]));
            for (let i = 1; i < n; i++)
                ctx.lineTo(xOf(i, n), yOf(values[i]));
            ctx.strokeStyle = colour;
            ctx.lineWidth = 1.5;
            ctx.lineJoin = "round";
            ctx.stroke();
            if (filled) {
                // Close the shape down to the baseline and fill it faintly.
                ctx.lineTo(xOf(n - 1, n), height);
                ctx.lineTo(xOf(0, n), height);
                ctx.closePath();
                ctx.fillStyle = Qt.rgba(colour.r, colour.g, colour.b, 0.15);
                ctx.fill();
            }
        };

        draw(secondary, secondaryColor, false);
        draw(series, color, true);
    }
}

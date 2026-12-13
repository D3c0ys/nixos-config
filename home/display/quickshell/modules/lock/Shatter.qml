// Shatter — breaks an item like a pane of glass. Cracks spread from a random
// impact point, the pieces jolt apart, then fly out and fall.
// Depends on: config/Theme.qml (timings, edge colour).
// Used by:    modules/lock/LockContent.qml (the password box, on lockout).
//
// Give it the item to break as `source`, placed exactly over that item and
// the same size. start() plays it, then `finished` fires and the source shows again.
//
// How: the pane is cut into pieces along rays from the impact point and rings
// around it (like a real impact: spider-web cracks). Each piece is a Shape
// whose outline is that piece, filled with a snapshot of the source
// (ShapePath.fillItem: the snapshot is mapped onto the Shape like a texture,
// so each piece shows exactly the part of the box it was cut from). While
// the pieces are up, the real source is hidden (hideSource).
// Every piece is clipped to the source's rounded-rectangle outline, so no
// piece has a square corner the box itself never had.
import QtQuick
import QtQuick.Shapes
import qs.config

Item {
    id: root

    required property Item source
    property real radius: 0             // the source's corner radius

    property var shards: []             // see build()
    property bool active: false         // pieces shown instead of the source
    property real crack: 0              // 0 → 1: crack lines appear, pieces jolt apart
    property real progress: 0           // 0 → 1: pieces flying
    readonly property real seconds: Theme.lockShatterDuration / 1000
    readonly property real gravity: 1600    // px/s²

    signal finished

    function start(): void {
        shards = build(width, height);
        crack = 0;
        progress = 0;
        active = true;
        sequence.restart();
    }

    // A convex outline of the rounded rectangle (each corner as a few
    // segments), clockwise on screen.
    function outline(w: real, h: real, r: real): var {
        const pts = [];
        const steps = 6;
        const corners = [[w - r, r, -90], [w - r, h - r, 0], [r, h - r, 90], [r, r, 180]];
        for (const c of corners)
            for (let s = 0; s <= steps; s++) {
                const a = (c[2] + 90 * s / steps) * Math.PI / 180;
                pts.push([c[0] + Math.cos(a) * r, c[1] + Math.sin(a) * r]);
            }
        return pts;
    }

    // Sutherland–Hodgman: the part of polygon `poly` inside convex `clip`.
    function clipPolygon(poly: var, clip: var, inside: var): var {
        let out = poly;
        for (let i = 0; i < clip.length && out.length > 0; i++) {
            const a = clip[i], b = clip[(i + 1) % clip.length];
            const side = p => (b[0] - a[0]) * (p[1] - a[1]) - (b[1] - a[1]) * (p[0] - a[0]);
            const sign = side(inside) >= 0 ? 1 : -1;
            const input = out;
            out = [];
            for (let j = 0; j < input.length; j++) {
                const p = input[j], q = input[(j + 1) % input.length];
                const sp = side(p) * sign, sq = side(q) * sign;
                if (sp >= 0)
                    out.push(p);
                if ((sp >= 0) !== (sq >= 0)) {
                    const t = sp / (sp - sq);
                    out.push([p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t]);
                }
            }
        }
        return out;
    }

    function build(w: real, h: real): var {
        const ix = w * (0.3 + Math.random() * 0.4);
        const iy = h * (0.3 + Math.random() * 0.4);

        // Rays: evenly spread, each nudged a bit so it doesn't look regular.
        const rays = 14;
        const angles = [];
        for (let i = 0; i < rays; i++)
            angles.push((i + 0.2 + Math.random() * 0.6) / rays * 2 * Math.PI);

        // Rings: small near the impact, wider further out; the last is far
        // outside the box so the outer pieces reach its edges.
        const radii = [0, 10, 28, 62, 120, 4 * w];
        const v = radii.map((r, k) => angles.map(a => {
            const rr = (k === 0 || k === radii.length - 1) ? r : r * (0.75 + Math.random() * 0.5);
            return [ix + Math.cos(a) * rr, iy + Math.sin(a) * rr];
        }));

        const clip = outline(w, h, Math.min(root.radius, h / 2, w / 2));
        const centre = [w / 2, h / 2];
        const result = [];
        for (let k = 0; k < radii.length - 1; k++) {
            for (let i = 0; i < rays; i++) {
                const n = (i + 1) % rays;
                const cell = k === 0 ? [[ix, iy], v[1][i], v[1][n]]
                                     : [v[k][i], v[k + 1][i], v[k + 1][n], v[k][n]];
                const poly = clipPolygon(cell, clip, centre);
                if (poly.length < 3)
                    continue;

                // Area (shoelace) and centre of the piece; drop slivers.
                let area = 0, cx = 0, cy = 0;
                for (let j = 0; j < poly.length; j++) {
                    const p = poly[j], q = poly[(j + 1) % poly.length];
                    const f = p[0] * q[1] - q[0] * p[1];
                    area += f;
                    cx += (p[0] + q[0]) * f;
                    cy += (p[1] + q[1]) * f;
                }
                area /= 2;
                if (Math.abs(area) < 3)
                    continue;
                cx /= 6 * area;
                cy /= 6 * area;

                // Fly away from the impact; pieces near it fly faster and go first.
                let dx = cx - ix, dy = cy - iy;
                const len = Math.hypot(dx, dy) || 1;
                dx /= len;
                dy /= len;
                const speed = (420 - k * 55) * (0.7 + Math.random() * 0.6);
                result.push({
                    path: poly.concat([poly[0]]).map(p => Qt.point(p[0], p[1])),
                    cx: cx,
                    cy: cy,
                    jx: dx * (1 + Math.random() * 2),    // jolt when it cracks
                    jy: dy * (1 + Math.random() * 2),
                    vx: dx * speed,
                    vy: dy * speed * 0.6 - 160 - Math.random() * 140,   // a little upward pop
                    spin: (Math.random() - 0.5) * 720,   // degrees per second
                    delay: k * 0.035 + Math.random() * 0.03
                });
            }
        }
        return result;
    }

    // The source, rendered to a texture the pieces are filled with.
    // live: keeps following the source (e.g. its red tint) while broken.
    ShaderEffectSource {
        id: snapshot
        sourceItem: root.active ? root.source : null
        hideSource: root.active
        live: true
        width: root.width
        height: root.height
        visible: false
    }

    Repeater {
        model: root.active ? root.shards : []

        Shape {
            id: shard
            required property var modelData
            readonly property real t: Math.max(0, root.progress * root.seconds - modelData.delay)

            width: root.width
            height: root.height
            preferredRendererType: Shape.CurveRenderer
            x: modelData.jx * root.crack + modelData.vx * t
            y: modelData.jy * root.crack + modelData.vy * t + 0.5 * root.gravity * t * t
            opacity: 1 - Math.pow(Math.min(1, t / (root.seconds * 0.85)), 2)
            transform: Rotation {
                origin.x: shard.modelData.cx
                origin.y: shard.modelData.cy
                angle: shard.modelData.spin * shard.t
            }

            ShapePath {
                fillItem: snapshot
                strokeWidth: 1
                strokeColor: Qt.rgba(1, 1, 1, 0.55 * root.crack)
                joinStyle: ShapePath.MiterJoin
                PathPolyline {
                    path: shard.modelData.path
                }
            }
        }
    }

    SequentialAnimation {
        id: sequence

        // Crack: lines appear and the pieces shift a pixel or two.
        NumberAnimation {
            target: root
            property: "crack"
            to: 1
            duration: 90
            easing.type: Easing.OutCubic
        }
        PauseAnimation {
            duration: Theme.lockCrackDuration
        }
        // Break.
        NumberAnimation {
            target: root
            property: "progress"
            to: 1
            duration: Theme.lockShatterDuration
            easing.type: Easing.Linear   // time itself; the motion curves come from the physics
        }
        ScriptAction {
            script: {
                root.active = false;
                root.shards = [];
                root.finished();
            }
        }
    }
}

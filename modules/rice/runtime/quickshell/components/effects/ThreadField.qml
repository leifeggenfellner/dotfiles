import QtQuick

// ── ThreadField ───────────────────────────────────────────────
// T1 popout backdrop (D-101): drifting motes joined by fine threads
// where two pass close, and threads reaching toward the pointer in a
// second tint. Meant to sit under an opaque veil, so only a faint
// movement shows through.
//
// Presentation-only. The mounting surface owns `running` (true only
// while its popout is open and motion is on); stopped, the field
// paints one still frame and costs nothing. Count and tints arrive
// already clamped and resolved by core/Effects.threadBackdrop.

Item {
    id: field

    property color tint: "transparent"   // motes and their threads
    property color reach: "transparent"  // threads to the pointer
    property int count: 36
    property bool running: false
    // Pointer in field coordinates, and whether it is inside.
    property point pointer: Qt.point(0, 0)
    property bool pointerInside: false
    // Gathering (D-103): each mote is drawn this far along the line to
    // `gatherPoint`: 0 drifts freely, 1 is every mote on the point, below 0
    // bursts them away from it.
    property real pull: 0
    property point gatherPoint: Qt.point(width / 2, height / 2)

    // Motes drift 4–12 px/s, under a pixel a frame at 20 fps.
    readonly property int frameInterval: 50
    // Thread opacity is drawn in this many steps, one stroke per step,
    // rather than one stroke per thread.
    readonly property int alphaSteps: 8
    property real linkDistance: 110
    property real reachDistance: 130

    property var _motes: []

    clip: true

    function _seed() {
        const motes = [];
        for (let i = 0; i < count; i++) {
            const a = Math.random() * Math.PI * 2;
            const speed = 4 + Math.random() * 8;   // px/s
            motes.push({
                x: Math.random() * width,
                y: Math.random() * height,
                vx: Math.cos(a) * speed,
                vy: Math.sin(a) * speed,
                r: 1 + Math.random() * 0.6
            });
        }
        _motes = motes;
    }

    function _step(dt) {
        const w = width, h = height;
        for (const m of _motes) {
            m.x += m.vx * dt;
            m.y += m.vy * dt;
            // Wrap past the edges so the density never thins.
            if (m.x < -10)
                m.x = w + 10;
            else if (m.x > w + 10)
                m.x = -10;
            if (m.y < -10)
                m.y = h + 10;
            else if (m.y > h + 10)
                m.y = -10;
        }
    }

    onWidthChanged: _reseed()
    onHeightChanged: _reseed()
    onCountChanged: _reseed()
    onTintChanged: canvas.requestPaint()
    onReachChanged: canvas.requestPaint()
    onPointerChanged: if (running)
        canvas.requestPaint()
    onPointerInsideChanged: canvas.requestPaint()
    onPullChanged: canvas.requestPaint()

    function _reseed() {
        if (width <= 0 || height <= 0)
            return;
        _seed();
        canvas.requestPaint();
    }

    Timer {
        interval: field.frameInterval
        repeat: true
        running: field.running && field.visible && field.width > 0
        onTriggered: {
            field._step(interval / 1000);
            canvas.requestPaint();
        }
    }

    Canvas {
        id: canvas
        anchors.fill: parent
        renderStrategy: Canvas.Cooperative

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const pull = field.pull, fx = field.gatherPoint.x, fy = field.gatherPoint.y;
            const motes = pull === 0 ? field._motes : field._motes.map(m => ({
                        x: m.x + (fx - m.x) * pull,
                        y: m.y + (fy - m.y) * pull,
                        r: m.r
                    }));
            const n = motes.length;
            const steps = field.alphaSteps;
            const t = field.tint, r = field.reach;
            // The pointer reaches only while the field is live: a still
            // frame (reduced motion) never follows the pointer.
            const ptr = field.running && field.pointerInside ? field.pointer : null;

            // Bucket each thread by its strength (1 − d / distance), so a
            // frame is a few batched strokes, not one per thread.
            function strokeBuckets(buckets, color, width) {
                ctx.lineWidth = width;
                for (let k = 0; k < steps; k++) {
                    const segs = buckets[k];
                    if (segs.length === 0)
                        continue;
                    ctx.strokeStyle = Qt.rgba(color.r, color.g, color.b, (k + 0.5) / steps * 0.9);
                    ctx.beginPath();
                    for (let s = 0; s < segs.length; s += 4) {
                        ctx.moveTo(segs[s], segs[s + 1]);
                        ctx.lineTo(segs[s + 2], segs[s + 3]);
                    }
                    ctx.stroke();
                }
            }
            function emptyBuckets() {
                const b = [];
                for (let k = 0; k < steps; k++)
                    b.push([]);
                return b;
            }

            const link = field.linkDistance, link2 = link * link;
            const threads = emptyBuckets();
            for (let i = 0; i < n; i++) {
                const a = motes[i];
                for (let j = i + 1; j < n; j++) {
                    const b = motes[j];
                    const dx = a.x - b.x, dy = a.y - b.y;
                    const d2 = dx * dx + dy * dy;
                    if (d2 < link2) {
                        const k = Math.min(steps - 1, Math.floor((1 - Math.sqrt(d2) / link) * steps));
                        threads[k].push(a.x, a.y, b.x, b.y);
                    }
                }
            }
            strokeBuckets(threads, t, 0.9);

            if (ptr) {
                const reachD = field.reachDistance, reach2 = reachD * reachD;
                const reaching = emptyBuckets();
                for (const m of motes) {
                    const px = m.x - ptr.x, py = m.y - ptr.y;
                    const d2 = px * px + py * py;
                    if (d2 < reach2) {
                        const k = Math.min(steps - 1, Math.floor((1 - Math.sqrt(d2) / reachD) * steps));
                        reaching[k].push(m.x, m.y, ptr.x, ptr.y);
                    }
                }
                strokeBuckets(reaching, r, 0.7);
            }

            ctx.fillStyle = Qt.rgba(t.r, t.g, t.b, 0.85);
            ctx.beginPath();
            for (const m of motes) {
                ctx.moveTo(m.x + m.r, m.y);
                ctx.arc(m.x, m.y, m.r, 0, Math.PI * 2);
            }
            ctx.fill();
        }
    }
}

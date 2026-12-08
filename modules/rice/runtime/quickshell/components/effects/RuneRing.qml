import QtQuick

// ── RuneRing ──────────────────────────────────────────────────
// A ring of glyphs standing on a circle, each turned to face outward
// (D-103). `written` (0..1) writes them in one after another, clockwise
// from the top; the mounting surface animates it. Presentation-only.

Item {
    id: ring

    property string glyphs: ""
    property string family: ""
    property real radius: 120
    property real glyphSize: 24
    property color color: "white"
    property real written: 1

    // Split by code point, not UTF-16 unit, so astral glyphs stay whole.
    readonly property var _glyphs: Array.from(glyphs)

    width: radius * 2 + glyphSize * 2
    height: width

    Repeater {
        model: ring._glyphs.length

        Text {
            required property int index
            readonly property real angle: index / ring._glyphs.length * Math.PI * 2 - Math.PI / 2
            // This glyph's share of `written`, eased in over two steps.
            readonly property real share: Math.max(0, Math.min(1, (ring.written * ring._glyphs.length - index) / 2))

            text: ring._glyphs[index]
            color: ring.color
            font.family: ring.family
            font.pixelSize: ring.glyphSize
            x: ring.width / 2 + Math.cos(angle) * ring.radius - width / 2
            y: ring.height / 2 + Math.sin(angle) * ring.radius - height / 2
            rotation: angle * 180 / Math.PI + 90
            opacity: share
            scale: 0.7 + 0.3 * share
        }
    }
}

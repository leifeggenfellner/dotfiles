import QtQuick

// ── SoulSea ───────────────────────────────────────────────────
// The "soul-sea" wallpaper scene (D-094): a dark sea under a black sun,
// seven cores on a tilted ring, ripples where the pointer passes. Port
// of docs/design/prototypes/sunless.html; the shader is
// shaders/soul-sea.frag (D-028, precompiled with qsb).
//
// Presentation only. The mounting surface supplies the tints (resolved
// from token refs), which cores to light, whether it may animate and
// whether ripples are allowed. This item owns the easing, the ripple
// ring buffer and the projection maths. While `running` is false it
// holds a still frame and requests no frames at all.
//
// Budget (S0, #97): half resolution at 30 fps, about 2.5 % of the
// render engine on an Intel Arc iGPU. Below half the saving is
// negligible, so these are fixed rather than theme-tunable.

Item {
    id: root

    // ── Inputs ──
    property bool running: false
    // Ripples and the pointer's shadow (bare workspace only).
    property bool ripples: true
    // Seven targets in 0..1: 1 = lit core, ~0.15 = ember.
    property var glowTargets: [0, 0, 0, 0, 0, 0, 0]
    property color corona: "white"
    property color core: "white"
    property color danger: "red"
    // Lock states (D-095): a refused passphrase, the unlock collapse, and
    // a faster ring while a passphrase is being checked (0..1).
    property real fail: 0
    property real open: 0
    property real spin: 0

    // ── Outputs ──
    readonly property bool hovered: pointer.containsMouse
    // False when the shader failed to load; the caller's still shows.
    readonly property bool ready: sea.status !== ShaderEffect.Error

    readonly property real renderScale: running ? 0.5 : 1
    readonly property int frameInterval: 33

    // ── Scene state (the prototype's S object) ──
    property real _t: 12
    property real _phase: 1.1
    property real _mx: 0.5
    property real _my: 0.5
    property real _tx: 0.5
    property real _ty: 0.5
    property real _hover: 0
    property real _hoverT: 0
    property var _glow: [0, 0, 0, 0, 0, 0, 0]
    property var _rips: [_noRipple, _noRipple, _noRipple, _noRipple, _noRipple, _noRipple, _noRipple, _noRipple]
    property int _ri: 0
    property real _lastRipMs: 0
    property real _lastU: -1
    property real _lastV: -1
    readonly property vector4d _noRipple: Qt.vector4d(0, 0, -100, 0)

    function _ease(rate, dt) {
        return 1 - Math.exp(-dt * rate);
    }

    function _horizon() {
        return 0.40 - (_my - 0.5) * 0.02;
    }

    // A ripple at uv (u, v) with origin bottom-left, for callers such as
    // the lock sending rings out from its field. Ignored above the
    // horizon. `strength` scales the swell (1 = a pointer ripple).
    function ripple(u, v, strength) {
        _ripple(u, v, strength ?? 1);
    }

    // A ripple at uv (u, v), in the sea's world coordinates: x across,
    // z = depth from the horizon's perspective projection.
    function _ripple(u, v, strength) {
        const h = _horizon();
        if (v >= h - 0.006)
            return;
        const asp = width / Math.max(1, height);
        const z = 1 / (h - v);
        const next = _rips.slice();
        next[_ri] = Qt.vector4d((u - 0.5) * asp * z + (_mx - 0.5) * 0.035, z, _t, strength ?? 1);
        _rips = next;
        _ri = (_ri + 1) % 8;
    }

    // A still frame still shows the right cores.
    onGlowTargetsChanged: if (!running)
        _glow = glowTargets.slice(0, 7)
    Component.onCompleted: _glow = glowTargets.slice(0, 7)

    onRipplesChanged: if (!ripples)
        _hoverT = 0

    Timer {
        interval: root.frameInterval
        repeat: true
        running: root.running && root.visible && root.ready
        onTriggered: {
            const dt = interval / 1000;
            root._t += dt;
            root._mx += (root._tx - root._mx) * root._ease(3.2, dt);
            root._my += (root._ty - root._my) * root._ease(3.2, dt);
            root._hover += (root._hoverT - root._hover) * root._ease(4, dt);
            const g = root._glow.slice();
            for (let i = 0; i < 7; i++) {
                const target = root.glowTargets[i] ?? 0;
                g[i] += (target - g[i]) * root._ease(target > g[i] ? 14 : 2.2, dt);
            }
            root._glow = g;
            root._phase += dt * (0.045 + root.spin * 1.6);
        }
    }

    // Rendered at renderScale through a layer, then upscaled.
    Item {
        anchors.fill: parent
        layer.enabled: true
        layer.smooth: true
        layer.textureSize: Qt.size(Math.max(1, Math.round(width * root.renderScale)), Math.max(1, Math.round(height * root.renderScale)))

        ShaderEffect {
            id: sea

            anchors.fill: parent
            visible: root.ready
            blending: false
            fragmentShader: Qt.resolvedUrl("shaders/soul-sea.qsb")

            property real time: root._t
            property real phase: root._phase
            property real hover: root._hover
            property real fail: root.fail
            property real open: root.open
            property vector2d mouse: Qt.vector2d(root._mx, root._my)
            property vector2d resolution: Qt.vector2d(Math.max(1, width), Math.max(1, height))
            property vector4d rip0: root._rips[0]
            property vector4d rip1: root._rips[1]
            property vector4d rip2: root._rips[2]
            property vector4d rip3: root._rips[3]
            property vector4d rip4: root._rips[4]
            property vector4d rip5: root._rips[5]
            property vector4d rip6: root._rips[6]
            property vector4d rip7: root._rips[7]
            property vector4d glowA: Qt.vector4d(root._glow[0], root._glow[1], root._glow[2], root._glow[3])
            property vector4d glowB: Qt.vector4d(root._glow[4], root._glow[5], root._glow[6], 0)
            property color ash: root.corona
            property color accent: root.core
            property color danger: root.danger
        }
    }

    // Hover only: clicks pass to nothing (the desktop has no targets).
    // A MouseArea, not a HoverHandler: the latter re-reports a still
    // pointer ~10×/s (S0).
    MouseArea {
        id: pointer

        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.NoButton

        onContainsMouseChanged: {
            if (containsMouse)
                return;
            root._tx = 0.5;
            root._ty = 0.5;
            root._hoverT = 0;
        }

        onPositionChanged: mouse => {
            if (!root.running)
                return;
            const u = mouse.x / Math.max(1, root.width);
            const v = 1 - mouse.y / Math.max(1, root.height);
            root._tx = u;
            root._ty = v;
            root._hoverT = root.ripples ? 1 : 0;
            if (!root.ripples)
                return;
            const now = Date.now();
            const du = u - root._lastU;
            const dv = v - root._lastV;
            if (now - root._lastRipMs > 170 && du * du + dv * dv > 0.0004) {
                root._ripple(u, v);
                root._lastRipMs = now;
                root._lastU = u;
                root._lastV = v;
            }
        }
    }
}

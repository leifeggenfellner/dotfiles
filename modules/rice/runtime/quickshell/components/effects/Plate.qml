import QtQuick
import "../../core"

// ── Plate ─────────────────────────────────────────────────────
// The "plate" wallpaper scene (D-097): motion over a painted still that
// awww already shows underneath. Fog banks the pointer parts, light
// that breathes where the painting glows, shafts and motes toward a
// light source, and a slow swirl, each where the motion map allows.
// The shader is shaders/plate.frag (D-028, precompiled with qsb).
//
// Presentation only. The mounting surface supplies the still and the
// motion map, the points, the tints, whether it may animate and whether
// the pointer may part the fog. This item owns the clock and the
// easing. While `running` is false it holds a still frame and requests
// no frames at all. Until both images load, and if the shader fails,
// it draws nothing and the still alone shows.
//
// Budget (#100 P1): half resolution at 30 fps, about Soul Sea's cost.
// Full resolution costs two to three times more for no visible gain,
// so these are fixed rather than theme-tunable.

Item {
    id: root

    // ── Inputs ──
    property bool running: false
    // The pointer parts the fog (bare workspace only).
    property bool interactive: true
    property url still: ""
    property url motion: ""
    // Plate uv, origin bottom-left.
    property vector2d lightAt: Qt.vector2d(0.5, 0.5)
    property vector2d centre: Qt.vector2d(0.5, 0.5)
    property real shafts: 0
    // Fog density gain (sky presets, D-046): 1 = as painted, up to 2.
    property real fogStrength: 1
    property color fogTint: "gray"
    property color lightTint: "white"

    // ── Outputs ──
    readonly property bool hovered: pointer.containsMouse
    readonly property bool ready: plateImage.status === Image.Ready && motionImage.status === Image.Ready && effect.status !== ShaderEffect.Error

    readonly property real renderScale: running ? 0.5 : 1
    readonly property int frameInterval: 33

    // ── Scene state ──
    // Starts mid-cycle so the first still frame already shows motion.
    property real _t: 20
    property real _mx: 0.5
    property real _my: 0.5
    property real _tx: 0.5
    property real _ty: 0.5
    property real _hover: 0
    property real _hoverT: 0

    function _ease(rate, dt) {
        return 1 - Math.exp(-dt * rate);
    }

    onInteractiveChanged: if (!interactive)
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
        }
    }

    // Sampled by the shader; never drawn themselves.
    Image {
        id: plateImage
        visible: false
        source: root.still
        asynchronous: true
        cache: false
    }
    Image {
        id: motionImage
        visible: false
        source: root.motion
        asynchronous: true
        smooth: true
    }

    // Rendered at renderScale through a layer, then upscaled.
    Item {
        anchors.fill: parent
        visible: opacity > 0
        opacity: root.ready ? 1 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: Motion.awaken.duration
                easing.type: Motion.awaken.easing
            }
        }
        layer.enabled: true
        layer.smooth: true
        layer.textureSize: Qt.size(Math.max(1, Math.round(width * root.renderScale)), Math.max(1, Math.round(height * root.renderScale)))

        ShaderEffect {
            id: effect

            anchors.fill: parent
            fragmentShader: Qt.resolvedUrl("shaders/plate.qsb")

            property real time: root._t
            property real hover: root._hover
            property real shafts: root.shafts
            property real fogStrength: Math.max(0, Math.min(2, root.fogStrength))
            property real plateAspect: plateImage.implicitHeight > 0 ? plateImage.implicitWidth / plateImage.implicitHeight : 1.6
            property vector2d mouse: Qt.vector2d(root._mx, root._my)
            property vector2d resolution: Qt.vector2d(Math.max(1, width), Math.max(1, height))
            property vector2d lightAt: root.lightAt
            property vector2d centre: root.centre
            property color fogTint: root.fogTint
            property color lightTint: root.lightTint
            property var plate: plateImage
            property var motion: motionImage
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

        onContainsMouseChanged: if (!containsMouse)
            root._hoverT = 0

        onPositionChanged: mouse => {
            if (!root.running)
                return;
            root._tx = mouse.x / Math.max(1, root.width);
            root._ty = 1 - mouse.y / Math.max(1, root.height);
            root._hoverT = root.interactive ? 1 : 0;
        }
    }
}

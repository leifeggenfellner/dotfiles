import Quickshell
import QtQuick
import QtQuick.Shapes
import "../../core"
import "../../components/effects"

// ── ThreadsAwakening ─────────────────────────────────────────
// The "threads" awakening (D-103), the Spell greeting a login. On the
// veil, threads drift in and pull toward one point; the point flares
// and the theme's runes write themselves in a ring around it while the
// title surfaces under the ring; after `hold`, threads and ring burst
// outward and thin as the veil lifts onto the desktop.
//
// Timing: Motion.spellGather, Motion.spellWrite, then the theme's hold
// and lift (AwakeningController adds the first two to its timer).
// Colours: threads in fg.primary, the flare and title in accent.primary.

Item {
    id: scene

    required property var awakening
    // Where a live wallpaper's sun would sit (the Soul Sea's black sun is
    // centred at 40 % of the height), so the reveal opens around it.
    readonly property point centre: Qt.point(width / 2, height * 0.40)
    readonly property real unit: Math.min(width, height)
    readonly property var ring: awakening.ring ?? null

    Rectangle {
        id: veil
        anchors.fill: parent
        color: Theme.colors.bg.sunken
    }

    ThreadField {
        id: threads
        anchors.fill: parent
        tint: Theme.colors.fg.primary
        count: Effects.maxThreadMotes
        linkDistance: scene.unit * 0.16
        gatherPoint: scene.centre
        running: true
        // Gathering is never complete: the knot keeps a little span.
        pull: 0
        opacity: 0
    }

    // The flare: a soft disc of the accent where the threads meet.
    Shape {
        id: flare
        readonly property real r: scene.unit * 0.09
        x: scene.centre.x - r
        y: scene.centre.y - r
        width: r * 2
        height: r * 2
        opacity: 0
        scale: 0.2
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: "transparent"
            fillGradient: RadialGradient {
                centerX: flare.r
                centerY: flare.r
                centerRadius: flare.r
                focalX: flare.r
                focalY: flare.r
                GradientStop {
                    position: 0
                    color: Theme.colors.accent.primary
                }
                GradientStop {
                    position: 0.25
                    color: Qt.rgba(Theme.colors.accent.primary.r, Theme.colors.accent.primary.g, Theme.colors.accent.primary.b, 0.45)
                }
                GradientStop {
                    position: 1
                    color: "transparent"
                }
            }
            PathAngleArc {
                centerX: flare.r
                centerY: flare.r
                radiusX: flare.r
                radiusY: flare.r
                startAngle: 0
                sweepAngle: 360
            }
        }
    }

    RuneRing {
        id: runes
        visible: scene.ring !== null
        glyphs: scene.ring ? scene.ring.glyphs : ""
        family: scene.ring ? scene.ring.family : ""
        radius: scene.unit * 0.16
        glyphSize: scene.unit * 0.028
        color: Theme.colors.fg.primary
        x: scene.centre.x - width / 2
        y: scene.centre.y - height / 2
        written: 0
    }

    Column {
        id: words
        anchors.horizontalCenter: parent.horizontalCenter
        y: scene.centre.y + scene.unit * 0.24
        spacing: Theme.metrics.space.sm
        opacity: 0

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: scene.awakening.title
            color: Theme.colors.accent.primary
            font.family: Theme.typography.families.display
            font.pointSize: Theme.typography.sizes.heading * 1.6
            font.italic: true
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: text.length > 0
            text: scene.awakening.subtitle
            color: Theme.colors.fg.muted
            font.family: Theme.typography.families.display
            font.pointSize: Theme.typography.sizes.heading
            font.italic: true
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Quickshell.env("USER") + "  ·  " + Qt.formatDateTime(new Date(), "dddd d MMMM  ·  HH:mm")
            color: Theme.colors.fg.subtle
            font.family: Theme.typography.families.sans
            font.pointSize: Theme.typography.sizes.small
        }
    }

    SequentialAnimation {
        running: true

        // Threads drift in and pull toward the point.
        ParallelAnimation {
            NumberAnimation {
                target: threads
                property: "opacity"
                to: 1
                duration: Motion.spellGather.duration * 0.5
            }
            NumberAnimation {
                target: threads
                property: "pull"
                to: 0.82
                duration: Motion.spellGather.duration
                easing.type: Easing.InOutCubic
            }
        }
        // The point flares; the runes write themselves around it.
        ParallelAnimation {
            NumberAnimation {
                target: flare
                property: "opacity"
                to: 1
                duration: Motion.spellWrite.duration * 0.3
                easing.type: Motion.spellWrite.easing
            }
            NumberAnimation {
                target: flare
                property: "scale"
                to: 1
                duration: Motion.spellWrite.duration * 0.5
                easing.type: Motion.spellWrite.easing
            }
            NumberAnimation {
                target: threads
                property: "pull"
                to: 0.7
                duration: Motion.spellWrite.duration
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: runes
                property: "written"
                to: 1
                duration: Motion.spellWrite.duration
                easing.type: Easing.InOutSine
            }
            SequentialAnimation {
                PauseAnimation {
                    duration: Motion.spellWrite.duration * 0.4
                }
                NumberAnimation {
                    target: words
                    property: "opacity"
                    to: 1
                    duration: Motion.spellWrite.duration * 0.6
                    easing.type: Motion.awaken.easing
                }
            }
        }
        PauseAnimation {
            duration: scene.awakening.hold
        }
        // Everything bursts outward and thins onto the desktop.
        ParallelAnimation {
            NumberAnimation {
                target: veil
                property: "opacity"
                to: 0
                duration: scene.awakening.lift
                easing.type: Easing.InOutSine
            }
            NumberAnimation {
                target: threads
                property: "pull"
                to: -1.2
                duration: scene.awakening.lift
                easing.type: Easing.InCubic
            }
            NumberAnimation {
                target: threads
                property: "opacity"
                to: 0
                duration: scene.awakening.lift
                easing.type: Easing.InQuad
            }
            NumberAnimation {
                target: runes
                property: "scale"
                to: 1.6
                duration: scene.awakening.lift
                easing.type: Easing.InCubic
            }
            NumberAnimation {
                targets: [runes, flare]
                property: "opacity"
                to: 0
                duration: scene.awakening.lift * 0.7
                easing.type: Easing.InQuad
            }
            NumberAnimation {
                target: words
                property: "opacity"
                to: 0
                duration: scene.awakening.lift * 0.45
                easing.type: Easing.InCubic
            }
        }
    }
}

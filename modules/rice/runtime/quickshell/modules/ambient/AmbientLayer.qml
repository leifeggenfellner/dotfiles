import Quickshell
import Quickshell.Wayland
import QtQuick
import "../../core"
import "../../components/effects"

// ── AmbientLayer ──────────────────────────────────────────────
// Per-monitor atmosphere surface (D-021): mounts the theme's
// resolved effect layers (core/Effects) between the wallpaper and
// application windows — or, while this screen shows a workspace
// with a mood (D-045), the mood's layers; under a plate scene
// (D-097) only the vignette. Input-transparent (empty mask) and mapped
// only while the governor says so — when ambient is off the window
// is unmapped and the Loader unloaded, so the steady-state cost is
// exactly zero (motion-contract budget).

PanelWindow {
    id: layerWin

    required property var modelData
    screen: modelData

    // A scene that paints its own atmosphere (D-097) keeps only the
    // vignette; the rest would double its fog.
    readonly property var _all: ShellState.moods[modelData.name]?.layers ?? Effects.layers
    readonly property var layers: ShellState.sceneOwnsAtmosphere ? _all.filter(l => l.type === "vignette") : _all

    visible: ShellState.ambientActive && layers.length > 0

    WlrLayershell.namespace: "rice-ambient"
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"

    // Empty input region: every event passes through to the desktop.
    mask: Region {}

    Loader {
        anchors.fill: parent
        active: layerWin.visible

        sourceComponent: Item {
            Repeater {
                model: layerWin.layers

                Loader {
                    id: effectMount

                    required property var modelData

                    anchors.fill: parent
                    sourceComponent: modelData.type === "fog" ? fogComponent
                        : modelData.type === "particles" ? particleComponent
                        : modelData.type === "vignette" ? vignetteComponent
                        : modelData.type === "rain" ? rainComponent
                        : null

                    onLoaded: {
                        item.tint = modelData.tint;
                        item.strength = modelData.strength;
                        if (modelData.type === "fog") {
                            item.speed = modelData.speed;
                            item.band = modelData.band;
                        } else if (modelData.type === "particles" || modelData.type === "rain") {
                            item.speed = modelData.speed;
                            item.count = modelData.count;
                        }
                    }
                }
            }

            Component {
                id: fogComponent
                FogLayer {
                    running: ShellState.ambientActive
                }
            }
            Component {
                id: particleComponent
                ParticleField {
                    running: ShellState.ambientActive
                }
            }
            Component {
                id: vignetteComponent
                VignetteLayer {}
            }
            Component {
                id: rainComponent
                RainLayer {
                    running: ShellState.ambientActive
                }
            }
        }
    }
}

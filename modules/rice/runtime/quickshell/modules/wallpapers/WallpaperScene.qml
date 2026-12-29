import Quickshell
import Quickshell.Wayland
import QtQuick
import "../../core"
import "../../components/effects"
import "../../services/hypr"
import "../../services/wallpaper"

// ── WallpaperScene ────────────────────────────────────────────
// Per-screen live wallpaper (D-094): the theme's declared scene
// (Theme.wallpaperScene) drawn above the still wallpaper that awww
// keeps drawing underneath. The window is transparent, so if the
// scene fails to load the still shows (D-028 fail-soft).
//
// It sits on the bottom layer, not the background: awww's surface is
// also on the background, and within one layer whichever maps last is
// on top. awww starts beside the shell at login, restarts from the
// wallpaper scripts and re-creates surfaces on hotplug, so sharing
// that layer would race. Bottom is still below every window.
//
// Policy is not decided here: AmbientController publishes
// ShellState.sceneRunning per screen, and this surface only reports
// whether the pointer is over it (ShellState.sceneHover).
//
// A "plate" scene (D-097) plays the entry whose still awww is showing
// (WallpaperState.current); AmbientController keeps the surface
// unmapped when there is none.
//
// Soul Sea's cores follow workspaces 1-7 on this screen: the active one is lit,
// occupied ones hold an ember. Ripples and the pointer's shadow only
// on a bare workspace (pointer events never reach tiled gaps anyway:
// Hyprland's resize grab zone covers them, S0).

PanelWindow {
    id: sceneWin

    required property var modelData
    screen: modelData

    readonly property string screenName: modelData.name
    readonly property var spec: Theme.wallpaperScene
    readonly property var plateSpec: Theme.scenePlateFor(WallpaperState.current)
    readonly property int activeWorkspace: HyprState.activeWorkspaceForScreen(screenName)
    readonly property bool bare: (HyprState.workspaceWindows[activeWorkspace] ?? 0) === 0
    readonly property var glowTargets: {
        const out = [];
        for (let id = 1; id <= 7; id++)
            out.push(id === activeWorkspace ? 1 : (HyprState.workspaceWindows[id] ?? 0) > 0 ? 0.15 : 0);
        return out;
    }

    // Unmaps (and lets SurfaceLoader unload it) when the theme has no
    // scene or the pref is off.
    visible: ShellState.sceneMounted || ShellState.sceneBlackout

    WlrLayershell.namespace: "rice-wallpaper"
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"

    function _reportHover(on) {
        if ((ShellState.sceneHover[screenName] ?? false) === on)
            return;
        const next = Object.assign({}, ShellState.sceneHover);
        next[screenName] = on;
        ShellState.sceneHover = next;
    }

    function _reportReady(on) {
        if ((ShellState.sceneReady[screenName] ?? false) === on)
            return;
        const next = Object.assign({}, ShellState.sceneReady);
        next[screenName] = on;
        ShellState.sceneReady = next;
    }

    Component.onDestruction: {
        _reportHover(false);
        _reportReady(false);
    }

    Loader {
        id: sceneLoader

        anchors.fill: parent
        sourceComponent: sceneWin.spec?.kind === "soul-sea" ? soulSea : sceneWin.plateSpec !== null ? plate : null
    }

    readonly property bool sceneReady: sceneLoader.item?.ready ?? false
    onSceneReadyChanged: _reportReady(sceneReady)

    Rectangle {
        anchors.fill: parent
        visible: ShellState.sceneBlackout
        color: "black"
    }

    Connections {
        target: sceneLoader.item
        ignoreUnknownSignals: true
        function onHoveredChanged() {
            sceneWin._reportHover(sceneLoader.item.hovered);
        }
    }

    Component {
        id: soulSea

        SoulSea {
            running: ShellState.sceneRunning[sceneWin.screenName] ?? false
            ripples: sceneWin.bare
            glowTargets: sceneWin.glowTargets
            corona: Effects.colorRef(sceneWin.spec.tints.corona)
            core: Effects.colorRef(sceneWin.spec.tints.core)
            danger: Effects.colorRef(sceneWin.spec.tints.danger)
        }
    }

    Component {
        id: plate

        Plate {
            readonly property var p: sceneWin.plateSpec
            running: ShellState.sceneRunning[sceneWin.screenName] ?? false
            interactive: sceneWin.bare
            still: "file://" + WallpaperState.current
            motion: Theme.assetUrl(p.motion)
            lightAt: Qt.vector2d(p.light[0], p.light[1])
            centre: p.centre ? Qt.vector2d(p.centre[0], p.centre[1]) : Qt.vector2d(0.5, 0.5)
            shafts: p.shafts ?? 0
            // Sky presets reach the scene's fog and light (D-046, D-097).
            fogTint: Effects.presetTint("fog", p.tints.fog)
            lightTint: Effects.presetTint("particles", p.tints.light)
            fogStrength: Effects.presetGain("fog")
        }
    }
}

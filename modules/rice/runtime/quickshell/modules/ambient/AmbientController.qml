import QtQuick
import Quickshell
import Quickshell.Io
import "../../core"
import "../../services/prefs"
import "../../services/power"
import "../../services/hypr"
import "../../services/mpris"
import "../../services/wallpaper"

// ── AmbientController ─────────────────────────────────────────
// The ambient governor (D-021): the ONLY place the run/pause
// policy for atmosphere effects lives. It composes user prefs
// (reduce-motion, ambient mode) with system state (battery,
// fullscreen) and pushes the verdict onto ShellState — because
// core and components may not import services, this modules-layer
// bridge is how the motion contract's T1 gating stays layer-legal.
//
// Instantiated once in shell.qml (not a singleton: it must run
// even when no ambient surface exists, since it also forwards the
// global reduce-motion pref that gates ALL motion).

Item {
    id: governor

    property bool idleHint: false

    // ── Lock-with-veil handoff (phase 6) ──────────────────────
    // Rice-owned choreography: fade the IdleVeil in, then spawn
    // rice-lock-screen. Every manual/tile/keybind lock path goes
    // through `lock-screen`, which routes here via IPC when rice is
    // up; otherwise it execs the lock directly (no veil).
    property bool lockInFlight: false
    property int lockInFlightSerial: 0
    property string _pendingLockVariant: ""

    // True while a session lock covers the desktop. Set over IPC by
    // rice-lock-screen (which clears it when the lock process exits),
    // so nothing behind the lock keeps rendering for hours.
    property bool locked: false

    // Some screen has layers to render: the theme's, or a mood's (D-045).
    readonly property bool hasLayers: {
        if (Effects.layers.length > 0)
            return true;
        for (const name in ShellState.moods)
            if ((ShellState.moods[name].layers ?? []).length > 0)
                return true;
        return false;
    }

    readonly property bool ambientAllowed: Theme.motion.ambient && Theme.motion.enabled && governor.hasLayers && !PrefsState.reduceMotion && PrefsState.ambientMode !== "off" && !PowerState.onBattery && !HyprState.anyFullscreen && !governor.locked

    readonly property bool idleAllowed: governor.idleHint && Theme.motion.ambient && Theme.motion.enabled && !PrefsState.reduceMotion && PrefsState.ambientMode !== "off" && !HyprState.anyFullscreen && !governor.locked
    // The sound bed (D-058) is opt-in and unmuted on top of the visual
    // gates, minus the visual-only ones, and gives way to any media.
    readonly property bool soundscapeAllowed: PrefsState.soundscape && !ShellState.soundMuted && PrefsState.ambientMode !== "off" && !PrefsState.reduceMotion && !PowerState.onBattery && !HyprState.anyFullscreen && !governor.locked && !MprisState.anyPlaying

    readonly property int lockHandoffDelay: PrefsState.reduceMotion ? 0 : 90

    // ── Live wallpaper scene (D-094) ──────────────────────────
    // Mounted whenever the theme declares a scene and the pref is on;
    // the still frame it holds costs nothing. It may animate only
    // under the same gates as ambience, and per screen only while the
    // desktop is exposed: a bare workspace, or the pointer over the
    // scene in the last `sceneGraceMs` (beside a floating window).
    // A plate scene (D-097) only has something to play when the still
    // on screen is one of its plates; another kind may list its stills
    // (D-104).
    readonly property bool sceneMountAllowed: Theme.wallpaperScene !== null && PrefsState.liveWallpaper && Theme.sceneFor(WallpaperState.current)
    readonly property bool sceneAllowed: governor.sceneMountAllowed && Theme.motion.enabled && !PrefsState.reduceMotion && PrefsState.ambientMode !== "off" && !PowerState.onBattery && !HyprState.anyFullscreen && !governor.locked
    readonly property int sceneGraceMs: 10000
    // screen name → epoch ms until which a recent hover keeps it exposed.
    property var _sceneGrace: ({})
    property var _sceneHoverWas: ({})

    function _sceneExposed(screenName) {
        const ws = HyprState.activeWorkspaceForScreen(screenName);
        if ((HyprState.workspaceWindows[ws] ?? 0) === 0)
            return true;
        if (ShellState.sceneHover[screenName] ?? false)
            return true;
        return (governor._sceneGrace[screenName] ?? 0) > Date.now();
    }

    function parseToggle(value) {
        const normalized = String(value).toLowerCase();
        return normalized === "on" || normalized === "true" || normalized === "1" || normalized === "yes";
    }

    function _spawnLock(variant) {
        const args = ["rice-lock-screen"];
        if (variant && variant.length > 0) {
            args.push("--variant");
            args.push(variant);
        }
        Quickshell.execDetached(args);
    }

    Binding {
        target: ShellState
        property: "reduceMotion"
        value: PrefsState.reduceMotion
    }

    // Hyprland's animations follow the same pref (D-047). The value is
    // passed along because prefs.json may not be written yet.
    Connections {
        target: PrefsState
        function onReduceMotionChanged() {
            Quickshell.execDetached(["env", "RICE_REDUCE_MOTION=" + (PrefsState.reduceMotion ? "1" : "0"), "rice-hyprland-theme", "--active"]);
        }
    }

    Binding {
        target: ShellState
        property: "ambientActive"
        value: governor.ambientAllowed
    }

    Binding {
        target: ShellState
        property: "sceneMounted"
        value: governor.sceneMountAllowed
    }

    readonly property int sceneBlackoutTimeoutMs: 6000
    readonly property bool _newThemeStillPersisted: (ManifestLoader.themesIndex[ManifestLoader.activeTheme]?.wallpapers ?? []).indexOf(WallpaperState.current) !== -1

    function _endBlackout() {
        if (ShellState.sceneBlackout && governor._newThemeStillPersisted) {
            ShellState.sceneBlackout = false;
            sceneBlackoutTimer.stop();
        }
    }

    on_NewThemeStillPersistedChanged: governor._endBlackout()

    Connections {
        target: ManifestLoader
        function onActiveThemeChanged() {
            if (!ManifestLoader.startupPointerResolved)
                return;
            ShellState.sceneBlackout = true;
            sceneBlackoutTimer.restart();
            governor._endBlackout();
        }
    }

    Timer {
        id: sceneBlackoutTimer
        interval: governor.sceneBlackoutTimeoutMs
        onTriggered: ShellState.sceneBlackout = false
    }

    // The plate kind draws fog and light over its painting (D-097), so
    // the ambient fog, particles and rain would double it.
    Binding {
        target: ShellState
        property: "sceneOwnsAtmosphere"
        value: governor.sceneMountAllowed && Theme.wallpaperScene?.kind === "plate"
    }

    Binding {
        target: ShellState
        property: "sceneRunning"
        value: {
            const out = {};
            for (const screen of Quickshell.screens)
                out[screen.name] = governor.sceneAllowed && governor._sceneExposed(screen.name);
            return out;
        }
    }

    // Hover ending starts that screen's grace period; the timer ticks
    // only while a grace period is pending, and re-evaluates the
    // verdict when it lapses.
    Connections {
        target: ShellState
        function onSceneHoverChanged() {
            const next = Object.assign({}, governor._sceneGrace);
            let started = false;
            for (const name in ShellState.sceneHover) {
                const now = ShellState.sceneHover[name] ?? false;
                if (!now && (governor._sceneHoverWas[name] ?? false)) {
                    next[name] = Date.now() + governor.sceneGraceMs;
                    started = true;
                }
            }
            governor._sceneHoverWas = Object.assign({}, ShellState.sceneHover);
            if (started) {
                governor._sceneGrace = next;
                sceneGraceTimer.restart();
            }
        }
    }

    Timer {
        id: sceneGraceTimer
        interval: 1000
        repeat: true
        onTriggered: {
            const now = Date.now();
            const next = {};
            for (const name in governor._sceneGrace)
                if (governor._sceneGrace[name] > now)
                    next[name] = governor._sceneGrace[name];
            governor._sceneGrace = next;
            if (Object.keys(next).length === 0)
                stop();
        }
    }

    Soundscape {
        id: soundscape
        allowed: governor.soundscapeAllowed
    }

    Binding {
        target: ShellState
        property: "idleApproaching"
        value: governor.idleAllowed
    }

    // Keep the veil handoff brief: it should acknowledge the lock command,
    // not make the user wait before the real lock surface appears.
    Timer {
        id: veilFadeTimer
        interval: governor.lockHandoffDelay
        repeat: false
        onTriggered: {
            const variant = governor._pendingLockVariant;
            governor._pendingLockVariant = "";
            governor._spawnLock(variant);
        }
    }

    // Pause only once the lock surface has had time to map, so the
    // veil doesn't drop out and flash the desktop mid-handoff.
    Timer {
        id: lockSettleTimer
        interval: 2000
        repeat: false
        onTriggered: governor.locked = true
    }

    // Failsafe: if the spawned lock never actually locks (child crashed,
    // wrong PATH, etc.) the veil would otherwise linger indefinitely.
    // 8s covers even the slowest Quickshell warm-start.
    Timer {
        id: veilWatchdog
        interval: 8000
        repeat: false
        onTriggered: {
            if (!governor.lockInFlight)
                return;
            console.warn("AmbientController: lockWithVeil watchdog fired; clearing veil");
            governor.idleHint = false;
            governor.lockInFlight = false;
        }
    }

    IpcHandler {
        target: "ambient"

        function status(): string {
            return JSON.stringify({
                active: ShellState.ambientActive,
                mode: PrefsState.ambientMode,
                reduceMotion: PrefsState.reduceMotion,
                themeAmbient: Theme.motion.ambient,
                layers: Effects.layers.length,
                onBattery: PowerState.onBattery,
                fullscreen: HyprState.anyFullscreen,
                idleHint: governor.idleHint,
                idleApproaching: ShellState.idleApproaching,
                lockInFlight: governor.lockInFlight,
                locked: governor.locked,
                scene: {
                    declared: Theme.wallpaperScene !== null,
                    kind: Theme.wallpaperScene?.kind ?? null,
                    plate: Theme.scenePlateFor(WallpaperState.current)?.still ?? null,
                    ownsAtmosphere: ShellState.sceneOwnsAtmosphere,
                    pref: PrefsState.liveWallpaper,
                    blackout: ShellState.sceneBlackout,
                    allowed: governor.sceneAllowed,
                    running: ShellState.sceneRunning,
                    hover: ShellState.sceneHover
                },
                soundscape: {
                    enabled: PrefsState.soundscape,
                    allowed: governor.soundscapeAllowed,
                    mediaPlaying: MprisState.anyPlaying,
                    playing: soundscape.playing,
                    layers: soundscape.playingLayers,
                    error: soundscape.error
                }
            });
        }
        function setMode(mode: string): void {
            PrefsState.setAmbientMode(mode);
        }
        // The sound bed is opt-in: setSoundscape on (needs sound unmuted).
        function setSoundscape(v: string): void {
            PrefsState.setSoundscape(governor.parseToggle(v));
        }
        // The live wallpaper scene (D-094): setLiveWallpaper off|on.
        function setLiveWallpaper(v: string): void {
            PrefsState.setLiveWallpaper(governor.parseToggle(v));
        }
        function setReduceMotion(v: string): void {
            PrefsState.setReduceMotion(governor.parseToggle(v));
        }
        function setIdleHint(v: string): void {
            const on = governor.parseToggle(v);
            governor.idleHint = on;
            // Off implies lock is done or was aborted — clear inflight
            // regardless of who set it (unlock, hypridle resume,
            // manual reset). Watchdog is reset to avoid a stale fire.
            if (!on) {
                governor.lockInFlight = false;
                veilWatchdog.stop();
            }
        }

        function setLocked(v: string): void {
            // Lock cues (D-057): a lock the user asked for (the veil
            // path, or a direct lock with no idle warning up) seals with
            // a sound; one the idle timer took does not (D-024). Unlock
            // is always the user returning.
            if (governor.parseToggle(v)) {
                if (!governor.locked && (governor.lockInFlight || !governor.idleHint))
                    Sound.play("lock");
                lockSettleTimer.restart();
                return;
            }
            if (governor.locked || lockSettleTimer.running)
                Sound.play("unlock");
            // Lock gone means the user is back: drop the veil state
            // too, same as setIdleHint("off").
            lockSettleTimer.stop();
            governor.locked = false;
            governor.idleHint = false;
            governor.lockInFlight = false;
            veilWatchdog.stop();
        }

        // Canonical veil-then-lock entry point. `variant` may be empty
        // to let rice-lock-screen resolve its own default (manifest
        // wins). Idempotent within a single fade window.
        function lockWithVeil(variant: string): void {
            if (governor.lockInFlight) {
                console.info("AmbientController: lockWithVeil debounced (inflight)");
                return;
            }
            governor.lockInFlightSerial++;
            governor.lockInFlight = true;
            governor._pendingLockVariant = variant || "";
            governor.idleHint = true;
            veilFadeTimer.restart();
            veilWatchdog.restart();
        }
    }
}

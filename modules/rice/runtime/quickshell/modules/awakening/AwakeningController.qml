import Quickshell
import Quickshell.Io
import QtQuick
import "../../core"
import "../../services/prefs"
import "../../services/wallpaper"

// ── AwakeningController ──────────────────────────────────────
// Session awakening (D-053): the first shell start of a login plays a
// full-screen fog-lift. A theme opts in with `widgets.awakening.settings`:
//
//   kind      "fog" (default) or "threads" (D-103: threads gather to a
//             point, a rune ring writes itself, then everything bursts
//             outward; its gather and write run before `hold`)
//   ring      threads only: { glyphs; family; }, the runes of the ring
//   title     line shown while the fog holds (required to opt in)
//   subtitle  smaller line under it
//   hold      ms the fog holds before lifting (0–3000, default 900)
//   lift      ms the fog takes to lift (300–5000, default 2400)
//   sound     semantic sound event played as it starts (muted default)
//
// Once per session: a marker in $XDG_RUNTIME_DIR keyed by the Hyprland
// instance signature. rice-shell restarts and rebuilds run inside the
// same Hyprland instance and find it, so only a fresh login plays. The
// marker is written even when the theme has no ritual, so switching
// theme mid-session never plays one late. Reduce-motion collapses it to
// nothing; the overlay never takes input either way.
//
//   quickshell -c rice ipc call awakening status
//   quickshell -c rice ipc call awakening trigger   (forced, for tests)

Item {
    id: controller

    readonly property var settings: Theme.widgetConfig("awakening").settings ?? ({})
    readonly property bool configured: typeof settings.title === "string" && settings.title.length > 0
    readonly property int hold: _ms(settings.hold, 900, 0, 3000)
    readonly property int lift: _ms(settings.lift, 2400, 300, 5000)
    readonly property string kind: settings.kind === "threads" ? "threads" : "fog"
    // What plays before `hold`: the words fading in, or the threads
    // gathering and the ring writing itself.
    readonly property int intro: kind === "threads" ? Motion.spellGather.duration + Motion.spellWrite.duration : Motion.awaken.duration

    readonly property int settleTimeout: 4000

    // "pending" until prefs and manifest are read, then the outcome of
    // the session check: played | seen | unconfigured | reduced.
    property string lastResult: "pending"
    property bool _checked: false
    readonly property bool _ready: PrefsState.ready && ManifestLoader.loaded

    property bool _held: false
    property bool _settleTimedOut: false
    property bool _restored: false
    property string _restoredWallpaper: ""
    property string liftReason: ""

    readonly property bool _scenesReady: {
        for (const screen of Quickshell.screens)
            if (!(ShellState.sceneReady[screen.name] ?? false))
                return false;
        return true;
    }
    readonly property bool wallpaperSettled: _restored && (_restoredWallpaper === "" || WallpaperState.current === _restoredWallpaper) && (!ShellState.sceneMounted || _scenesReady)

    on_HeldChanged: _maybeLift()
    on_SettleTimedOutChanged: _maybeLift()
    onWallpaperSettledChanged: _maybeLift()

    on_ReadyChanged: _check()
    Component.onCompleted: _check()

    function _ms(value, fallback, lo, hi) {
        return Math.max(lo, Math.min(hi, typeof value === "number" ? Math.round(value) : fallback));
    }

    function _check() {
        if (_checked || !_ready)
            return;
        _checked = true;
        marker.running = true;
    }

    // Returns the outcome; plays only when the theme opts in and motion
    // is allowed.
    function play() {
        if (!configured)
            return "unconfigured";
        if (!Motion.enabled)
            return "reduced";
        if (ShellState.awakening !== null)
            return "played";
        Sound.play(settings.sound ?? "");
        const ring = settings.ring;
        ShellState.awakening = {
            kind: kind,
            title: settings.title,
            subtitle: typeof settings.subtitle === "string" ? settings.subtitle : "",
            hold: hold,
            lift: lift,
            ring: ring && typeof ring.glyphs === "string" && typeof ring.family === "string" ? ring : null
        };
        _held = false;
        _settleTimedOut = false;
        liftReason = "";
        ShellState.awakeningLifting = false;
        holdTimer.interval = intro + hold;
        holdTimer.restart();
        if (!_restored && !restoreWait.running)
            restoreWait.running = true;
        return "played";
    }

    function _maybeLift() {
        if (ShellState.awakening === null || ShellState.awakeningLifting || !_held)
            return;
        if (!wallpaperSettled && !_settleTimedOut)
            return;
        liftReason = wallpaperSettled ? "settled" : "timeout";
        settleTimer.stop();
        ShellState.awakeningLifting = true;
        done.interval = lift + 400;
        done.restart();
    }

    Process {
        id: marker
        command: ["sh", "-c", "m=\"${XDG_RUNTIME_DIR:-/tmp}/rice-awakened-${HYPRLAND_INSTANCE_SIGNATURE:-none}\"; [ -e \"$m\" ] && exit 1; : > \"$m\""]
        onExited: code => controller.lastResult = code === 0 ? controller.play() : "seen"
    }

    Process {
        id: restoreWait
        command: ["sh", "-c", "m=\"${XDG_RUNTIME_DIR:-/tmp}/wallpaper-restored-${HYPRLAND_INSTANCE_SIGNATURE:-none}\"; for _ in $(seq 1 100); do if [ -e \"$m\" ]; then printf 'restored:'; exec cat \"$m\"; fi; sleep 0.1; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text.startsWith("restored:"))
                    return;
                controller._restoredWallpaper = text.slice("restored:".length).trim();
                controller._restored = true;
            }
        }
    }

    Timer {
        id: holdTimer
        onTriggered: {
            controller._held = true;
            settleTimer.restart();
        }
    }

    Timer {
        id: settleTimer
        interval: controller.settleTimeout
        onTriggered: controller._settleTimedOut = true
    }

    Timer {
        id: done
        onTriggered: {
            ShellState.awakening = null;
            ShellState.awakeningLifting = false;
        }
    }

    IpcHandler {
        target: "awakening"

        function status(): string {
            return JSON.stringify({
                configured: controller.configured,
                kind: controller.kind,
                active: ShellState.awakening !== null,
                lifting: ShellState.awakeningLifting,
                wallpaperSettled: controller.wallpaperSettled,
                liftReason: controller.liftReason,
                lastResult: controller.lastResult,
                hold: controller.hold,
                lift: controller.lift
            });
        }

        function trigger(): string {
            controller.lastResult = controller.play();
            return controller.lastResult;
        }
    }
}

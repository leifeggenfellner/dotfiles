pragma Singleton
import QtQuick
import Quickshell.Io

// ── ShellState ────────────────────────────────────────────────
// UI-only shell state: which surfaces are visible. System state
// lives in services/; nothing here touches the OS.
//
// Surfaces bind visibility to these flags and never self-show.
// External control: quickshell -p <runtime> ipc call shell <fn>

Item {
    id: shell

    property bool topBarVisible: true
    property bool launcherOpen: false
    property bool dashboardOpen: false
    property bool switcherOpen: false
    property bool wallpapersOpen: false
    property bool satchelOpen: false
    property bool notificationsOpen: false
    property bool osdVisible: false
    property string osdKind: "volume"
    property int osdSerial: 0
    property bool debugVisible: false
    // Window inspector overlay (D-043). Written by modules/inspector's
    // controller (IPC show/hide/toggle); the overlay only reads it.
    property bool inspectorVisible: false

    // ── Ambient & motion flags (D-021/D-022) ──────────────────
    // Pushed by modules/ambient/AmbientController: the policy needs
    // services (prefs, power, compositor), which nothing below the
    // modules layer may import. Core and components only READ these.
    property bool reduceMotion: false
    property bool ambientActive: false
    property bool idleApproaching: false
    property bool soundMuted: true
    // Live wallpaper scene (D-094). sceneMounted: the theme has a scene
    // and the pref is on. sceneRunning: screen name → true while that
    // screen's scene may animate; otherwise it holds a still frame.
    // sceneHover: screen name → pointer over that screen's scene,
    // written by the scene surface for the governor to read.
    property bool sceneMounted: false
    property bool sceneBlackout: false
    // A mounted scene that paints its own atmosphere (the plate kind,
    // D-097): ambient fog, particles and rain stay off; the vignette
    // stays. Set by AmbientController.
    property bool sceneOwnsAtmosphere: false
    property var sceneRunning: ({})
    property var sceneHover: ({})
    property var sceneReady: ({})
    // Cue names silenced one by one (D-057), from PrefsState.
    property var soundOff: []
    property bool doNotDisturb: false

    // ── Sky conditions (D-046) ───────────────────────────────
    // Pushed by modules/sky/SkyController: the active subset of
    // "fullMoon" | "rain" | "fog". Effects presets and surface copy key
    // on these names; nothing here knows what a theme does with them.
    property var skyConditions: []
    function skyHas(condition) {
        return skyConditions.indexOf(condition) !== -1;
    }

    // ── Workspace moods (D-045) ──────────────────────────────
    // Pushed by modules/mood/MoodController: { screenName: mood }
    // for screens showing a workspace the theme gives a mood, where a
    // mood is { workspace, title, backdrop, dnd, sound, layers, veil } —
    // layers already resolved by core/Effects, or null for the theme's
    // own; veil null or { tint, wash, density } for the backdrop.
    // Derived, never persisted: leaving the workspace, or restarting
    // the shell, recomputes it.
    property var moods: ({})
    readonly property bool moodQuiet: {
        for (const name in moods)
            if (moods[name].dnd === true)
                return true;
        return false;
    }

    // ── Flavor events (D-030) ────────────────────────────────
    // Runtime-owned garnish triggered by modules/lore and surfaces.
    // Themes provide only settings text/phrases; shell state carries
    // the transient event edge for overlays to observe.
    property int flavorEventSerial: 0
    property string flavorEventText: ""
    property string flavorEventKind: ""
    property int fogSurgeSerial: 0

    function triggerFlavorEvent(text, kind, surge) {
        if (!text || text.length === 0)
            return;
        flavorEventText = text;
        flavorEventKind = kind && kind.length > 0 ? kind : "flavor";
        flavorEventSerial++;
        if (surge)
            triggerFogSurge();
    }

    function triggerFogSurge() {
        fogSurgeSerial++;
    }

    // One-shot startup reveal: flips shortly after load so surface
    // contents fade in (Motion.awaken) instead of popping. UI binds
    // to the flag; with motion disabled the reveal is instant.
    property bool awakened: false
    Timer {
        interval: 120
        running: !shell.awakened
        onTriggered: shell.awakened = true
    }

    // Session awakening (D-053): while the login fog-lift plays,
    // { title, subtitle, hold, lift } resolved from theme settings;
    // null otherwise. Written by modules/awakening's controller; the
    // overlay only reads it.
    property var awakening: null
    property bool awakeningLifting: false

    // Single-open popout (L-002): the widgetId whose popout is up.
    property string activePopout: ""

    function togglePopout(widgetId) {
        activePopout = (activePopout === widgetId) ? "" : widgetId;
    }
    function closePopout() {
        activePopout = "";
    }

    // Center-stage surfaces are mutually exclusive.
    function openLauncher() {
        dashboardOpen = false;
        switcherOpen = false;
        wallpapersOpen = false;
        satchelOpen = false;
        activePopout = "";
        launcherOpen = true;
    }
    function closeLauncher() {
        launcherOpen = false;
    }
    function toggleLauncher() {
        launcherOpen ? closeLauncher() : openLauncher();
    }

    function toggleDashboard() {
        launcherOpen = false;
        switcherOpen = false;
        wallpapersOpen = false;
        satchelOpen = false;
        activePopout = "";
        dashboardOpen = !dashboardOpen;
    }
    function closeDashboard() {
        dashboardOpen = false;
    }
    function toggleSwitcher() {
        launcherOpen = false;
        dashboardOpen = false;
        wallpapersOpen = false;
        satchelOpen = false;
        activePopout = "";
        switcherOpen = !switcherOpen;
    }
    function closeSwitcher() {
        switcherOpen = false;
    }
    function toggleWallpapers() {
        launcherOpen = false;
        dashboardOpen = false;
        switcherOpen = false;
        satchelOpen = false;
        activePopout = "";
        wallpapersOpen = !wallpapersOpen;
    }
    function closeWallpapers() {
        wallpapersOpen = false;
    }
    function toggleSatchel() {
        launcherOpen = false;
        dashboardOpen = false;
        switcherOpen = false;
        wallpapersOpen = false;
        activePopout = "";
        satchelOpen = !satchelOpen;
    }
    function closeSatchel() {
        satchelOpen = false;
    }
    function toggleNotifications() {
        notificationsOpen = !notificationsOpen;
    }
    // ── Workspace carousel (D-067, D-069) ────────────────────
    // The full-screen workspace overview: the screen it shows on
    // ("" = closed) and the workspace its front card faces. Written
    // by modules/workspaceCarousel; the surface only reads it.
    property string carouselScreen: ""
    property int carouselWorkspace: 0

    function showCarousel(screenName, workspaceId) {
        if (!screenName)
            return;
        launcherOpen = false;
        dashboardOpen = false;
        switcherOpen = false;
        wallpapersOpen = false;
        satchelOpen = false;
        activePopout = "";
        carouselScreen = screenName;
        carouselWorkspace = workspaceId;
    }
    function hideCarousel() {
        carouselScreen = "";
    }
    // ── Window ornaments (D-074) ─────────────────────────────
    // True while windows animate to new places after a compositor
    // event; the ornaments fade out until they settle. Written by
    // modules/windowOrnaments/OrnamentController.
    property bool windowsSettling: false

    function showOsd(kind) {
        osdKind = kind === "brightness" ? "brightness" : "volume";
        osdVisible = true;
        osdSerial++;
    }
    function hideOsd() {
        osdVisible = false;
    }
    function toggleOsd() {
        osdVisible ? hideOsd() : showOsd(osdKind);
    }
    function toggleTopBar() {
        topBarVisible = !topBarVisible;
    }
    function setInspectorVisible(on) {
        inspectorVisible = !!on;
    }
    function toggleDebug() {
        debugVisible = !debugVisible;
    }

    IpcHandler {
        target: "shell"

        function toggleLauncher(): void {
            shell.toggleLauncher();
        }
        function toggleDashboard(): void {
            shell.toggleDashboard();
        }
        function closeDashboard(): void {
            shell.closeDashboard();
        }
        function toggleSwitcher(): void {
            shell.toggleSwitcher();
        }
        function toggleWallpapers(): void {
            shell.toggleWallpapers();
        }
        function toggleSatchel(): void {
            shell.toggleSatchel();
        }
        function closeSatchel(): void {
            shell.closeSatchel();
        }
        function toggleNotifications(): void {
            shell.toggleNotifications();
        }
        function toggleOsd(): void {
            shell.toggleOsd();
        }
        function showOsd(kind: string): void {
            shell.showOsd(kind);
        }
        function hideOsd(): void {
            shell.hideOsd();
        }
        function toggleTopBar(): void {
            shell.toggleTopBar();
        }
        function toggleDebug(): void {
            shell.toggleDebug();
        }
        function togglePopout(widgetId: string): void {
            shell.togglePopout(widgetId);
        }
    }
}

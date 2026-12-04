import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Io

// Sunless lock (D-095): the Soul Sea, with the clock inside the black
// sun and the passphrase written as Spell runes on the water.
//
// Loaded by the lock host (ThemeLock / ThemeLockPreview), which supplies
// sddm, userModel, sessionModel, keyboard, lockState and sceneComponents
// by scope. Colours and fonts come from the active manifest through
// RICE_SUNLESS_LOCK_* (rice-lock-screen); the literals below are only
// fallbacks. The scene is the runtime's soul-sea component; if it is
// missing or fails, the still Soul Sea shows and the lock still works.
//
// Real text always sits beside the Spell's voice: "Password", "Wrong
// password", "Caps Lock is on". Runes never encode the typed character.

Rectangle {
    id: root

    width: Screen.width
    height: Screen.height
    color: "#060608"

    readonly property real s: height / 1080

    function _env(name, fallback) {
        const v = Quickshell.env(name);
        return v && String(v).length > 0 ? String(v) : fallback;
    }
    function _on(name) {
        return ["1", "on", "true", "yes"].indexOf(_env(name, "").toLowerCase()) >= 0;
    }

    // ── Theme ──
    readonly property color fg: _env("RICE_SUNLESS_LOCK_FG", "#d8d5ce")
    readonly property color muted: _env("RICE_SUNLESS_LOCK_MUTED", "#8e8b93")
    readonly property color subtle: _env("RICE_SUNLESS_LOCK_SUBTLE", "#5b5962")
    readonly property color accent: _env("RICE_SUNLESS_LOCK_ACCENT", "#f4efe4")
    readonly property color warn: _env("RICE_SUNLESS_LOCK_WARN", "#c2a15a")
    readonly property color danger: _env("RICE_SUNLESS_LOCK_DANGER", "#c7313f")
    readonly property color corona: _env("RICE_SUNLESS_LOCK_CORONA", "#d8d5ce")
    readonly property color coreTint: _env("RICE_SUNLESS_LOCK_CORE", "#f4efe4")
    readonly property color sceneDanger: _env("RICE_SUNLESS_LOCK_SCENE_DANGER", "#a3202f")
    readonly property string displayFont: _env("RICE_SUNLESS_LOCK_DISPLAY", "Cormorant Garamond")
    readonly property string sansFont: _env("RICE_SUNLESS_LOCK_SANS", "IBM Plex Sans")
    readonly property string monoFont: _env("RICE_SUNLESS_LOCK_MONO", "JetBrainsMono Nerd Font")
    readonly property string stillSource: {
        const v = _env("RICE_SUNLESS_LOCK_STILL", "");
        return v.length === 0 ? "" : v.indexOf("://") > 0 ? v : "file://" + v;
    }

    readonly property bool reduceMotion: _on("RICE_LOCK_REDUCE_MOTION")
    // The host holds the lock this long after success (D-084).
    readonly property int unlockDuration: reduceMotion ? 0 : 450

    // ── Host state (shared with the black surfaces on other outputs) ──
    readonly property bool _hasSharedLockState: typeof lockState !== "undefined" && lockState !== null
    property string localPassword: ""
    property bool localPending: false
    property string localError: ""
    readonly property string passwordText: _hasSharedLockState ? lockState.password : localPassword
    readonly property bool authPending: _hasSharedLockState ? lockState.authPending : localPending
    readonly property bool authFailed: _hasSharedLockState ? lockState.authFailed : localError.length > 0
    readonly property bool capsLock: typeof keyboard !== "undefined" && keyboard !== null && keyboard.capsLock
    readonly property bool isPreview: typeof sddm !== "undefined" && sddm.hostName === "preview"
    readonly property string sleeper: typeof userModel !== "undefined" && userModel.lastUser ? userModel.lastUser : _env("USER", "traveler")

    function setPassword(value) {
        if (!authPending && authFailed && value.length > passwordText.length)
            setError("");
        if (_hasSharedLockState)
            lockState.password = value;
        else
            localPassword = value;
    }
    function setPending(on) {
        if (_hasSharedLockState)
            lockState.authPending = on;
        else
            localPending = on;
    }
    function setError(msg) {
        if (_hasSharedLockState) {
            lockState.authFailed = msg.length > 0;
            lockState.errorMessage = msg;
        } else {
            localError = msg;
        }
    }

    // ── Motion state ──
    property bool leaving: false
    property bool idle: false
    property real failLevel: 0
    property real openLevel: 0

    function wake() {
        idle = false;
        idleTimer.restart();
    }

    Timer {
        id: idleTimer
        interval: 30000
        running: true
        onTriggered: root.idle = true
    }

    // ── The scene: runtime soul-sea over the still ──
    Image {
        anchors.fill: parent
        source: root.stillSource
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        visible: !scene.item || !scene.item.ready
    }

    Loader {
        id: scene
        anchors.fill: parent
        sourceComponent: typeof sceneComponents !== "undefined" && sceneComponents ? (sceneComponents["soul-sea"] ?? null) : null

        Binding {
            target: scene.item
            when: scene.item !== null
            property: "running"
            value: !root.reduceMotion && (!root.idle || root.leaving || root.failLevel > 0)
        }
        Binding {
            target: scene.item
            when: scene.item !== null
            property: "glowTargets"
            value: root.leaving ? [1, 1, 1, 1, 1, 1, 1] : root.coreGlow
        }
        Binding {
            target: scene.item
            when: scene.item !== null
            property: "fail"
            value: root.failLevel
        }
        Binding {
            target: scene.item
            when: scene.item !== null
            property: "open"
            value: root.openLevel
        }
        Binding {
            target: scene.item
            when: scene.item !== null
            property: "spin"
            value: root.authPending ? 1 : 0
        }
        onLoaded: {
            item.corona = root.corona;
            item.core = root.coreTint;
            item.danger = root.sceneDanger;
            item.ripples = !root.reduceMotion;
        }
    }

    // Pointer movement wakes the scene (the scene's own MouseArea takes
    // hover for parallax and ripples; this one only listens).
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
        cursorShape: Qt.ArrowCursor
        onPositionChanged: root.wake()
    }

    // ── Cores light as you type ──
    // Each keystroke lights the next core, which then cools.
    property var coreGlow: [0, 0, 0, 0, 0, 0, 0]
    property var _litAt: [0, 0, 0, 0, 0, 0, 0]

    function lightCore(i) {
        const lit = _litAt.slice();
        lit[i % 7] = Date.now();
        _litAt = lit;
        coolTimer.restart();
        _cool();
    }
    function _cool() {
        const now = Date.now();
        const g = [];
        let any = false;
        for (let i = 0; i < 7; i++) {
            const v = Math.max(0, 1 - (now - _litAt[i]) / 900);
            g.push(v);
            any = any || v > 0;
        }
        coreGlow = g;
        if (!any)
            coolTimer.stop();
    }
    Timer {
        id: coolTimer
        interval: 60
        repeat: true
        onTriggered: root._cool()
    }

    // ── Layout: the sun sits at 40 % down, radius 8.5 % of the height ──
    readonly property real sunY: height * 0.40
    readonly property real sunR: height * 0.085
    readonly property real horizonY: height * 0.60

    Text {
        id: clock
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.sunY - height / 2
        text: Qt.formatTime(clockTick.now, "HH:mm")
        color: root.fg
        font.family: root.displayFont
        font.weight: Font.Light
        font.pixelSize: Math.min(root.width * 0.035, root.sunR * 0.72)
        font.features: {
            "tnum": 1,
            "lnum": 1
        }
        opacity: root.leaving ? 0 : 1
        Behavior on opacity {
            NumberAnimation {
                duration: root.unlockDuration * 0.6
            }
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.sunY + root.sunR + root.height * 0.035
        text: Qt.formatDate(clockTick.now, "dddd d MMMM").toUpperCase()
        color: root.muted
        font.family: root.monoFont
        font.pixelSize: 12 * root.s
        font.letterSpacing: 12 * root.s * 0.24
        opacity: root.leaving ? 0 : 1
    }

    QtObject {
        id: clockTick
        property date now: new Date()
    }
    Timer {
        interval: 1000
        repeat: true
        running: true
        onTriggered: clockTick.now = new Date()
    }

    // ── On the water ──
    Text {
        id: spellLine
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.horizonY + root.height * 0.05
        text: root.authPending ? "[The Spell considers.]" : "[Sleeper: " + root.sleeper + "]   [The Dream Realm is waiting.]"
        color: root.muted
        font.family: root.displayFont
        font.italic: true
        font.pixelSize: 20 * root.s
        opacity: root.leaving ? 0 : 0.9
    }

    Item {
        id: field

        readonly property real fieldW: Math.max(360 * root.s, root.width * 0.24)
        width: fieldW
        height: 44 * root.s
        anchors.horizontalCenter: parent.horizontalCenter
        y: spellLine.y + spellLine.height + root.height * 0.045
        opacity: root.leaving ? 0 : 1

        Text {
            anchors.left: parent.left
            anchors.bottom: parent.top
            anchors.bottomMargin: 6 * root.s
            text: "Password"
            color: root.subtle
            font.family: root.sansFont
            font.pixelSize: 11 * root.s
            font.letterSpacing: 1.2 * root.s
        }

        // The rule on the water.
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 1
            color: root.authFailed ? root.danger : input.activeFocus && root.passwordText.length > 0 ? root.fg : root.subtle
            opacity: 0.8
            Behavior on color {
                ColorAnimation {
                    duration: 220
                }
            }
        }

        Text {
            anchors.centerIn: runeRow
            visible: root.passwordText.length === 0 && root.heldRunes.length === 0
            text: "[Speak your True Name.]"
            color: root.subtle
            font.family: root.displayFont
            font.italic: true
            font.pixelSize: 17 * root.s
        }

        // Runes for the typed characters, newest on the right; the row
        // scrolls so the newest rune stays in view.
        Item {
            id: runeRow
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 8 * root.s
            clip: true

            Row {
                id: runes
                readonly property real runeH: 24 * root.s
                spacing: 7 * root.s
                anchors.verticalCenter: parent.verticalCenter
                x: Math.min((parent.width - width) / 2, parent.width - width - caret.width - 6 * root.s)

                Repeater {
                    model: root.runeModel
                    delegate: Rune {
                        required property int modelData
                        required property int index
                        glyph: modelData
                        h: runes.runeH
                        fresh: index === root.runeModel.length - 1 && root.freshRune
                    }
                }
            }

            // The submitted runes, held while the Spell considers them:
            // ash while checking, crimson fading out when refused, the
            // flame on unlock.
            Row {
                id: heldRow
                spacing: runes.spacing
                anchors.verticalCenter: parent.verticalCenter
                x: Math.max(0, (parent.width - width) / 2)
                opacity: root.heldState === "fail" ? 0 : 1
                Behavior on opacity {
                    enabled: root.heldState === "fail" && !root.reduceMotion
                    SequentialAnimation {
                        PauseAnimation {
                            duration: 250
                        }
                        NumberAnimation {
                            duration: 600
                            easing.type: Easing.InCubic
                        }
                    }
                }

                Repeater {
                    model: root.heldRunes
                    delegate: Rune {
                        required property int modelData
                        glyph: modelData
                        h: runes.runeH
                        reveal: false
                        tint: root.heldState === "fail" ? root.danger : root.heldState === "open" ? root.accent : root.muted
                    }
                }
            }

            Rectangle {
                id: caret
                width: 2 * root.s
                height: runes.runeH
                anchors.verticalCenter: parent.verticalCenter
                x: root.runeModel.length > 0 ? runes.x + runes.width + 6 * root.s : (parent.width - width) / 2
                color: root.accent
                visible: input.activeFocus && !root.authPending && (root.runeModel.length > 0 || caretBlink.on)
                opacity: caretBlink.on ? 1 : 0.15

                QtObject {
                    id: caretBlink
                    property bool on: true
                }
                Timer {
                    interval: 530
                    repeat: true
                    running: !root.reduceMotion && caret.visible
                    onTriggered: caretBlink.on = !caretBlink.on
                }
            }
        }

        // The real input: invisible, holds focus and the text.
        TextInput {
            id: input
            anchors.fill: parent
            opacity: 0
            echoMode: TextInput.Password
            inputMethodHints: Qt.ImhNoPredictiveText | Qt.ImhSensitiveData | Qt.ImhNoAutoUppercase
            focus: true
            readOnly: root.authPending
            onTextEdited: if (!root.authPending)
                root.setPassword(text)
            onAccepted: root.doLogin()
            Keys.onEscapePressed: root.setPassword("")
            Binding {
                target: input
                property: "text"
                value: root.passwordText
            }
        }

        Text {
            id: message
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.bottom
            anchors.topMargin: 12 * root.s
            text: root.authFailed ? "Wrong password" : root.capsLock ? "Caps Lock is on" : ""
            color: root.authFailed ? root.danger : root.warn
            font.family: root.sansFont
            font.pixelSize: 12 * root.s
            font.letterSpacing: 0.6 * root.s
            visible: text.length > 0
        }
    }

    // ── Runes ──
    // The twenty Spell runes (docs/design/shadow-slave-sunless.md), on a
    // 10 × 16 grid in a -1 -1 12 18 box; some carry a shadow core disc.
    // S4 replaces these with the Sunless Runes font.
    readonly property var runePaths: ["M5 1V15M5 5L8.5 2.5M5 5L1.5 2.5", "M2 1V15M2 3L8 7L2 11", "M5 1V15M1.5 6L8.5 10", "M2 15V1L8 5V15", "M5 1V15M5 9L9 13M5 9L1 13", "M1.5 4L5 1L8.5 4M5 1V15M2.5 15H7.5", "M2 1L8 15M8 1L2 15", "M5 1V15M5 6L8.5 9.5L5 13", "M2 1V15M8 1V15M2 8L8 5", "M5 1V8M5 8L1.5 15M5 8L8.5 15", "M5 1V15M2 4L8 7M2 10L8 13", "M1.5 1L5 5L8.5 1M5 5V15", "M5 1V15M5 1L9 5M5 15L1 11", "M2 1V12L5 15L8 12V1", "M5 1L8.5 5L5 9L1.5 5ZM5 9V15", "M8 1V15M8 4L2 1M8 10L2 7", "M5 1V15M2 6L5 8L8 6", "M2 1L5 4L8 1M2 15L5 12L8 15M5 4V12", "M8 1L2 5.5L8 10L2 15", "M2 4V15M8 1V12M2 4L8 1M2 15L8 12"]
    readonly property var runeCores: [[5, 11], null, [5, 3], null, null, null, [5, 8], null, null, [5, 4], null, [5, 12], null, null, null, null, [5, 13], null, null, null]

    property var runeModel: []
    property var heldRunes: []
    property string heldState: "" // "" | "pending" | "fail" | "open"
    property bool freshRune: false

    // Keep one rune per character: new characters get random runes
    // (never the same as the one before), removed ones drop off the end.
    onPasswordTextChanged: {
        const n = passwordText.length;
        const next = runeModel.slice(0, Math.min(n, runeModel.length));
        let last = next.length > 0 ? next[next.length - 1] : -1;
        const added = n - next.length;
        for (let i = 0; i < added; i++) {
            let r = Math.floor(Math.random() * 20);
            if (r === last)
                r = (r + 1 + Math.floor(Math.random() * 19)) % 20;
            next.push(r);
            last = r;
        }
        runeModel = next;
        if (added > 0) {
            freshRune = !reduceMotion;
            lightCore(n - 1);
        }
        wake();
    }

    component Rune: Item {
        id: rune

        property int glyph: 0
        property real h: 24
        property bool fresh: false
        property color tint: root.fg
        // Typed runes fade in; held ones (already on screen) do not.
        property bool reveal: true
        readonly property real k: h / 18

        width: 12 * k
        height: h

        // A new rune is cut in the flame, then cools to the ash.
        property color ink: fresh ? root.accent : (root.leaving ? root.accent : tint)
        Behavior on ink {
            enabled: !root.reduceMotion
            ColorAnimation {
                duration: rune.tint === root.danger ? 120 : 900
            }
        }
        opacity: reveal && !root.reduceMotion ? 0 : 1
        Component.onCompleted: opacity = 1
        Behavior on opacity {
            enabled: !root.reduceMotion
            NumberAnimation {
                duration: 260
                easing.type: Easing.OutCubic
            }
        }
        Timer {
            running: rune.fresh
            interval: 280
            onTriggered: rune.fresh = false
        }

        Shape {
            x: rune.k
            y: rune.k
            width: 10
            height: 16
            scale: rune.k
            transformOrigin: Item.TopLeft
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: rune.ink
                strokeWidth: 1.35
                fillColor: "transparent"
                capStyle: ShapePath.SquareCap
                joinStyle: ShapePath.MiterJoin
                PathSvg {
                    path: root.runePaths[rune.glyph]
                }
            }
            ShapePath {
                readonly property var c: root.runeCores[rune.glyph]
                strokeColor: "transparent"
                fillColor: c ? rune.ink : "transparent"
                PathAngleArc {
                    centerX: parent.c ? parent.c[0] : 0
                    centerY: parent.c ? parent.c[1] : 0
                    radiusX: 1.1
                    radiusY: 1.1
                    startAngle: 0
                    sweepAngle: 360
                }
            }
        }
    }

    // ── Corners ──
    // Bottom left: the essence glance (battery) with its real value.
    FileView {
        id: battery
        path: "/sys/class/power_supply/BAT0/capacity"
        watchChanges: false
    }
    Timer {
        interval: 60000
        repeat: true
        running: true
        onTriggered: battery.reload()
    }
    Text {
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.margins: 64 * root.s
        readonly property string pct: battery.text().trim()
        visible: pct.length > 0
        text: "[ESSENCE] " + pct + "%"
        color: root.muted
        font.family: root.monoFont
        font.pixelSize: 12 * root.s
        font.letterSpacing: 12 * root.s * 0.18
        opacity: root.leaving ? 0 : 0.85
    }

    // Bottom right: power actions, as on the other locks.
    Row {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 64 * root.s
        spacing: 28 * root.s
        opacity: root.leaving ? 0 : 1

        Repeater {
            model: [
                {
                    label: "Restart",
                    act: "reboot"
                },
                {
                    label: "Shut down",
                    act: "powerOff"
                }
            ]
            delegate: Text {
                id: action
                required property var modelData
                text: modelData.label
                color: actionMa.containsMouse ? root.fg : root.subtle
                font.family: root.sansFont
                font.pixelSize: 12 * root.s
                font.letterSpacing: 0.8 * root.s
                MouseArea {
                    id: actionMa
                    anchors.fill: parent
                    anchors.margins: -6 * root.s
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (typeof sddm !== "undefined")
                            sddm[action.modelData.act]();
                    }
                }
            }
        }
    }

    // ── Unlock: cores fall into the sun, the corona flares, fade to black ──
    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: root.leaving ? 1 : 0
        visible: opacity > 0
        Behavior on opacity {
            NumberAnimation {
                duration: root.unlockDuration
                easing.type: Easing.InCubic
            }
        }
    }

    NumberAnimation {
        id: openAnim
        target: root
        property: "openLevel"
        from: 0
        to: 1
        duration: root.unlockDuration
        easing.type: Easing.InOutCubic
    }

    NumberAnimation {
        id: failAnim
        target: root
        property: "failLevel"
        from: 1
        to: 0
        duration: root.reduceMotion ? 1 : 2000
        easing.type: Easing.OutCubic
    }

    // Three rings go out across the water from the field.
    Timer {
        id: failRings
        property int left: 0
        interval: 220
        repeat: true
        onTriggered: {
            if (scene.item)
                scene.item.ripple(0.5 + (left - 2) * 0.04, 1 - (field.y + field.height) / root.height, 1.4);
            left -= 1;
            if (left <= 0)
                stop();
        }
    }

    Timer {
        id: heldClear
        interval: root.reduceMotion ? 1 : 900
        onTriggered: {
            root.heldRunes = [];
            root.heldState = "";
        }
    }

    function doLogin() {
        if (authPending || passwordText.length === 0)
            return;
        const user = typeof userModel !== "undefined" ? userModel.lastUser : "";
        const password = passwordText;
        heldClear.stop();
        heldState = "pending";
        heldRunes = runeModel.slice();
        setPending(true);
        setPassword("");
        if (typeof sddm !== "undefined")
            sddm.login(user, password, typeof sessionModel !== "undefined" ? Math.max(0, sessionModel.lastIndex) : 0);
    }

    Connections {
        target: typeof sddm !== "undefined" ? sddm : null
        function onLoginSucceeded() {
            root.setPending(false);
            root.setError("");
            root.heldState = "open";
            root.leaving = true;
            if (!root.reduceMotion)
                openAnim.start();
        }
        function onLoginFailed() {
            root.setPending(false);
            root.setError("Wrong password");
            root.setPassword("");
            root.wake();
            if (!root.reduceMotion) {
                failAnim.restart();
                failRings.left = 3;
                failRings.restart();
            }
            root.heldState = "fail";
            heldClear.restart();
            input.forceActiveFocus();
        }
    }

    // Focus: take it on load and keep it through the auth round-trip.
    Keys.onPressed: root.wake()
    Timer {
        interval: 300
        running: true
        onTriggered: input.forceActiveFocus()
    }
    onActiveFocusChanged: if (activeFocus)
        input.forceActiveFocus()
}

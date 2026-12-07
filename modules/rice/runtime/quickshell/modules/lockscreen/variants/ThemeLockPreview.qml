import QtQuick
import QtQuick.Window
import Quickshell
import "../../../components/effects"

Item {
    id: root

    property string themePath: Quickshell.env("RICE_LOCK_THEME_PATH")

    readonly property var sddm: fakeSddm
    readonly property var userModel: fakeUserModel
    readonly property var sessionModel: fakeSessionModel
    readonly property var config: ({})
    readonly property var lockState: sharedLockState
    // RICE_LOCK_PREVIEW_CAPS=1 shows a theme's Caps Lock warning.
    readonly property QtObject keyboard: QtObject {
        property bool numLock: false
        property bool capsLock: ["1", "on", "true", "yes"].indexOf((Quickshell.env("RICE_LOCK_PREVIEW_CAPS") || "").toLowerCase()) >= 0
    }

    // Same contract as ThemeLock (D-095).
    readonly property var sceneComponents: ({
            "soul-sea": soulSeaComponent,
            "plate": plateComponent
        })

    Component {
        id: soulSeaComponent
        SoulSea {}
    }

    Component {
        id: plateComponent
        Plate {}
    }

    QtObject {
        id: sharedLockState

        property string password: ""
        property bool authPending: false
        property bool authFailed: false
        property string errorMessage: ""
    }

    QtObject {
        id: fakeSddm
        signal loginFailed
        signal loginSucceeded
        property string hostName: "preview"

        // RICE_LOCK_PREVIEW_ACCEPT=<word> lets that word "succeed", so a
        // theme's unlock can be watched; nothing is ever unlocked here.
        function login(user, password, sessionIndex) {
            const accept = Quickshell.env("RICE_LOCK_PREVIEW_ACCEPT") || "";
            if (accept.length > 0 && password === accept) {
                console.warn("Lock preview: accepted the preview word");
                loginSucceeded();
                return;
            }
            console.warn("Lock preview: login suppressed for", user, "session", sessionIndex);
            loginFailed();
        }

        function reboot() {
            console.warn("Lock preview: reboot suppressed");
        }

        function powerOff() {
            console.warn("Lock preview: powerOff suppressed");
        }
    }

    ListModel {
        id: fakeUserModel
        property string lastUser: Quickshell.env("USER") || "traveler"
        property int lastIndex: 0
        function rowCount() {
            return count;
        }
        Component.onCompleted: append({
            name: lastUser,
            realName: lastUser,
            icon: "",
            homeDir: "/home/" + lastUser
        })
    }

    ListModel {
        id: fakeSessionModel
        property int lastIndex: 0
        function rowCount() {
            return count;
        }
        Component.onCompleted: append({
            name: "Preview",
            file: "preview.desktop"
        })
    }

    Window {
        id: previewWindow
        width: 1280
        height: 720
        visible: true
        color: "black"
        title: "Theme lockscreen preview (no session lock)"

        Loader {
            anchors.fill: parent
            source: root.themePath.length > 0 ? "file://" + root.themePath + "/Main.qml" : ""
            onLoaded: item.forceActiveFocus()
            onStatusChanged: {
                if (status === Loader.Error)
                    console.error("Lock preview: failed to load", source);
            }
        }
    }
}

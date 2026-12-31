pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// The lock screen (see ../../wayland-session/lock-screen.bash). shell.qml is the
// login screen.
//
// It closes in on the time's colon like an iris. Nothing can draw the windows once
// they're locked, so that part is a picture of them. Once it's unlocked, a copy of
// it fades away over the real ones.
ShellRoot {
    id: root

    // Where the pictures go, or nothing to skip closing in
    readonly property string pictures: Quickshell.env("PICTURES") ?? ""
    readonly property bool hidden: lock.secure && Login.covered

    function cover(): void {
        if (lock.locked)
            return;
        patience.stop();
        lock.locked = true;
    }

    Component.onCompleted: {
        Login.opens = true;
        if (pictures === "") {
            cover();
            return;
        }
        Login.ink = 0;
        Login.iris = 1;
        camera.running = true;
        patience.start();
    }

    // Whether anything can still be seen matters to lock-on-sleep
    onHiddenChanged: {
        if (hidden)
            Quickshell.execDetached(["sh", "-c", 'touch "$LOCKED"; [ -z "$PICTURES" ] || rm -f "$PICTURES"/*.ppm']);
    }

    Process {
        id: camera
        // lock-screen.bash is taking them, and holds this until it's done
        command: ["flock", `${root.pictures}/camera`, "true"]
        onExited: root.cover()
    }

    // Locking matters more than how it looks
    Timer {
        id: patience
        interval: 500
        onTriggered: {
            Login.iris = 0;
            Login.ink = 1;
            root.cover();
        }
    }

    WlSessionLock {
        id: lock

        onSecureChanged: {
            if (secure && !Login.covered)
                Login.close();
        }

        WlSessionLockSurface {
            id: surface

            color: Theme.desk

            Image {
                anchors.fill: parent
                visible: !Login.covered
                cache: false
                source: Login.covered || !surface.screen ? "" : `file://${root.pictures}/${surface.screen.name}.ppm`
            }

            Iris {
                anchors.fill: parent
                visible: !Login.covered
            }

            Face {
                anchors.fill: parent
                // Restarting would lose what's open, and anyone could do it
                actions: [["Sleep", "suspend"]]
            }

            Corners {
                anchors.fill: parent
            }
        }
    }

    // Unlocking takes the lock screen away at once, so wait for its copies
    property int copies: 0

    function unlock(): void {
        if (!waiting.running)
            return;
        waiting.stop();
        Login.done();
    }

    onCopiesChanged: {
        if (copies >= Quickshell.screens.length)
            unlock();
    }

    // Unlocking matters more than how it looks
    Timer {
        id: waiting
        interval: 200
        running: Login.mode === "in"
        onTriggered: Login.done()
    }

    Variants {
        model: Login.mode === "in" ? Quickshell.screens : []

        PanelWindow {
            id: copy

            required property ShellScreen modelData
            property bool drawn: false

            onDrawnChanged: root.copies++

            screen: modelData
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            // Clicks go through it
            mask: Region {}
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            WlrLayershell.namespace: "lock-screen"

            Item {
                id: fading

                anchors.fill: parent
                opacity: 1 - Login.fade

                Rectangle {
                    anchors.fill: parent
                    color: Theme.desk
                }

                Face {
                    anchors.fill: parent
                    actions: []
                }
            }

            Connections {
                function onFrameSwapped(): void {
                    copy.drawn = true;
                }

                target: fading.Window.window
            }

            Corners {
                anchors.fill: parent
            }
        }
    }

    Unlocker {
        onUnlocked: {
            // No longer locked, as far as lock-on-sleep is concerned
            Quickshell.execDetached(["sh", "-c", 'rm -f "$LOCKED"']);
            lock.locked = false;
            Login.uncover();
        }
    }

    Connections {
        function onOpened(): void {
            // Any other code means it didn't unlock
            Qt.exit(Number(Quickshell.env("UNLOCKED")));
        }

        target: Login
    }

    Process {
        running: true
        command: ["dconf", "watch", "/org/gnome/desktop/interface/color-scheme"]

        stdout: SplitParser {
            // dconf also prints the key and empty lines
            onRead: line => {
                if (line.includes("'"))
                    Theme.system = line;
            }
        }
    }
}

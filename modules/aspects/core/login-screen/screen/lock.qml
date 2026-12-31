import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// The lock screen (see ../../wayland-session/lock-screen.bash). shell.qml is the
// login screen.
ShellRoot {
    WlSessionLock {
        id: lock

        locked: true
        onSecureChanged: {
            if (secure)
                Quickshell.execDetached(["touch", Quickshell.env("LOCKED")]);
        }

        WlSessionLockSurface {
            color: Theme.desk

            Face {
                anchors.fill: parent
                // Restarting would lose what's open, and anyone could do it
                actions: [["Sleep", "suspend"]]
            }
        }
    }

    Unlocker {
        onUnlocked: {
            lock.locked = false;
            leave.start();
        }
    }

    // Gives the compositor a moment to hear about it
    Timer {
        id: leave
        interval: 100
        // Any other code means it didn't unlock
        onTriggered: Qt.exit(Number(Quickshell.env("UNLOCKED")))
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

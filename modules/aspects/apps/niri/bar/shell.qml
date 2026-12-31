import QtQuick
import Quickshell
import Quickshell.Io

// Niri's side bar. Quickshell reloads it whenever a file here is saved.
ShellRoot {
    id: root

    PersistentProperties {
        id: state

        // Peek keeps the bar on screen, with the edge of the next column across
        // from it. Tuck hides the bar when windows need the space.
        property bool tuck: false

        reloadableId: "state"
    }

    // Mod+B runs `qs -c niri ipc call bar toggle`, and Mod+F calls `full`
    IpcHandler {
        function toggle(): void {
            state.tuck = !state.tuck;
        }

        function full(): void {
            Niri.fullAsked();
        }

        target: "bar"
    }

    Variants {
        model: Quickshell.screens

        Desktop {
            tuck: state.tuck
        }
    }
}

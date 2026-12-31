import QtQuick
import Quickshell
import Quickshell.Io

// Niri's side bar. Quickshell reloads it whenever a file here is saved.
ShellRoot {
    id: root

    signal levelChanged(kind: string, percent: int, muted: bool)

    PersistentProperties {
        id: state

        // Peek keeps the bar on screen, with the edge of the next column across
        // from it. Tuck hides the bar when windows need the space.
        property bool tuck: false

        reloadableId: "state"
    }

    // Mod+B runs `qs -c niri ipc call bar toggle`, and Mod+F calls `full`. The volume
    // and brightness keys call `level`, through core.wayland-session.
    IpcHandler {
        function toggle(): void {
            state.tuck = !state.tuck;
        }

        function full(): void {
            Niri.fullAsked();
        }

        function level(kind: string, percent: int, muted: bool): void {
            root.levelChanged(kind, percent, muted);
        }

        target: "bar"
    }

    Reveal {
        id: reveal
    }

    Variants {
        model: reveal.covered ? Quickshell.screens : []

        Desktop {
            id: desktop

            tuck: state.tuck

            Connections {
                function onLevelChanged(kind: string, percent: int, muted: bool): void {
                    desktop.showLevel(kind, percent, muted);
                }

                target: root
            }
        }
    }
}

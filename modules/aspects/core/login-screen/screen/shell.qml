import QtQuick
import Quickshell
import Quickshell.Wayland

// The login screen. lock.qml is the lock screen.
ShellRoot {
    Greeter {}

    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property ShellScreen modelData

            screen: modelData
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            exclusionMode: ExclusionMode.Ignore
            color: Theme.desk
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            WlrLayershell.namespace: "login-screen"

            Face {
                anchors.fill: parent
            }

            Corners {
                anchors.fill: parent
            }
        }
    }
}

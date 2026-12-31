pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Fades into the desktop after signing in, like the lock screen does (see
// ../../../core/login-screen/screen/lock.qml). It covers the screen in the login
// screen's colour while the bar loads behind it.
Scope {
    id: root

    // Empty unless someone just signed in
    property string colour: ""
    // Whether the bar can load without being seen
    property bool covered: false
    // How far it has faded away, from 0 to 1
    property real fade: 0

    Component.onCompleted: {
        colour = marker.text().trim();
        if (colour === "") {
            covered = true;
            return;
        }
        // Only once, not whenever the bar restarts
        Quickshell.execDetached(["rm", "-f", marker.path]);
        patience.start();
    }

    onCoveredChanged: {
        if (colour !== "")
            fading.start();
    }

    // ../../../core/login-screen/_module.nix writes this
    FileView {
        id: marker

        path: `${Quickshell.env("XDG_RUNTIME_DIR")}/login-desk`
        blockLoading: true
        printErrors: false
    }

    // The bar matters more than how it appears
    Timer {
        id: patience

        interval: 500
        onTriggered: root.covered = true
    }

    SequentialAnimation {
        id: fading

        // For the bar to draw itself, and to find out if it's dark mode
        PauseAnimation {
            duration: 250
        }
        NumberAnimation {
            target: root
            property: "fade"
            to: 1
            duration: 140
            easing.type: Easing.OutQuad
        }
        ScriptAction {
            script: root.colour = ""
        }
    }

    Variants {
        model: root.colour !== "" ? Quickshell.screens : []

        PanelWindow {
            id: cover

            required property ShellScreen modelData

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
            WlrLayershell.namespace: "niri-bar-reveal"

            Rectangle {
                id: colour

                anchors.fill: parent
                color: root.colour || "transparent"
                opacity: 1 - root.fade
            }

            // Round corners, like the login screen's
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    fillColor: "black"
                    strokeWidth: -1
                    fillRule: ShapePath.OddEvenFill

                    PathRectangle {
                        width: cover.width
                        height: cover.height
                    }
                    PathRectangle {
                        width: cover.width
                        height: cover.height
                        radius: Theme.screenRadius
                    }
                }
            }

            Connections {
                function onFrameSwapped(): void {
                    root.covered = true;
                }

                target: colour.Window.window
            }
        }
    }
}

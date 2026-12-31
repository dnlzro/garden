pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

// What's on the screen: the time, which gives way to the password or to Touch ID,
// and a line of text at the bottom
Item {
    id: root

    // Buttons at the bottom, and what each one tells systemctl to do
    property var actions: [["Sleep", "suspend"], ["Restart", "reboot"], ["Shut down", "poweroff"]]
    readonly property string time: Qt.formatTime(clock.date, "HHmm")
    readonly property bool resting: (Login.mode === "idle" || Login.mode === "back") && Login.count === 0 && Login.covered
    readonly property color ink: Login.red ? Theme.red : Theme.ink

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    // Takes the keys, but its text isn't shown
    TextInput {
        id: field

        focus: true
        opacity: 0
        width: 1
        height: 1
        echoMode: TextInput.NoEcho
        cursorVisible: false
        maximumLength: 512
        readOnly: !Login.editable
        onTextEdited: Login.edit(text)
        onAccepted: Login.submit()

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape)
                Login.edit("");
            // Wayland doesn't say whether Caps Lock is on, but letters give it away
            if (/^\p{L}$/u.test(event.text))
                Login.capsLock = (event.text !== event.text.toLowerCase()) !== Boolean(event.modifiers & Qt.ShiftModifier);
            else if (event.key === Qt.Key_CapsLock)
                Login.capsLock = false;
        }

        Connections {
            function onTypedChanged(): void {
                if (field.text !== Login.typed)
                    field.text = Login.typed;
            }

            target: Login
        }
    }

    Item {
        id: centre

        x: Math.round(root.width / 2)
        y: Math.round(root.height / 2)

        Repeater {
            model: [-30.5, -13.5, 13.5, 30.5]

            Text {
                required property int index
                required property real modelData

                x: modelData - width / 2
                y: -height / 2
                text: root.time[index]
                color: Theme.ink
                opacity: root.resting ? 1 : 0
                font.family: Theme.font
                font.pixelSize: 28
                font.features: {
                    "tnum": 1
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: root.resting ? 200 : 120
                    }
                }
            }
        }

        Glyph {
            x: -width / 2 + (Login.mode === "finger" ? Login.shake : 0)
            y: -height / 2
            width: 40
            height: 40
            open: Login.open
            merge: Login.merge
            dot: Login.dot
            visible: Login.covered
            pulsing: Login.finger === "reading" && Login.open === 1
            color: root.ink
            // The first character's dot takes over from the colon
            opacity: Login.count > 0 && !Login.byFinger || Login.mode === "in" && !Login.byFinger ? 0 : 1

            Behavior on opacity {
                NumberAnimation {
                    duration: 150
                }
            }
            Behavior on color {
                ColorAnimation {
                    duration: 150
                }
            }
        }

        Repeater {
            model: 64

            Rectangle {
                id: dot

                required property int index
                readonly property int count: Math.min(64, Login.count)
                readonly property bool on: index < count
                property real pulse: 1

                // The ones that aren't on yet wait where they'll appear. When they
                // all leave at once, they stay where they were.
                property real place: 0
                // The first one of a new password doesn't come from where it was in
                // the last one, unless that's still fading out
                property int before: 0
                property bool sliding: false
                function put(): void {
                    sliding = before > 0 || opacity > 0;
                    before = count;
                    if (count > 0)
                        place = Login.mode === "in" && !Login.opens ? 0 : (index - (count - 1) / 2) * Math.min(13, 640 / count);
                }
                onCountChanged: put()
                Connections {
                    function onModeChanged(): void {
                        dot.put();
                    }

                    target: Login
                }

                x: place - 3.5 + (Login.mode === "wrong" ? Login.shake : 0)
                y: -3.5
                width: 7
                height: 7
                radius: 3.5
                color: root.ink
                scale: !on ? 0 : Login.mode === "in" && !Login.opens ? Login.dotSize / 7 : 1
                opacity: on && (Login.mode !== "in" || Login.opens) && !Login.byFinger ? pulse : 0
                visible: opacity > 0

                Behavior on place {
                    enabled: dot.sliding

                    NumberAnimation {
                        duration: 300
                        easing.type: Easing.OutCubic
                    }
                }
                Behavior on scale {
                    NumberAnimation {
                        duration: 250
                        easing.type: Easing.OutCubic
                    }
                }
                Behavior on opacity {
                    enabled: Login.mode !== "checking"

                    NumberAnimation {
                        duration: Login.mode === "in" ? 350 : 200
                    }
                }
                Behavior on color {
                    ColorAnimation {
                        duration: 150
                    }
                }

                SequentialAnimation on pulse {
                    running: Login.mode === "checking" && dot.on
                    loops: Animation.Infinite
                    onStopped: dot.pulse = 1

                    PauseAnimation {
                        duration: (dot.index * 70) % 900
                    }
                    NumberAnimation {
                        to: 0.25
                        duration: 450
                        easing.type: Easing.InOutSine
                    }
                    NumberAnimation {
                        to: 1
                        duration: 450
                        easing.type: Easing.InOutSine
                    }
                    PauseAnimation {
                        duration: 900 - (dot.index * 70) % 900
                    }
                }
            }
        }
    }

    // Shows the pointer and the power controls for a moment
    MouseArea {
        id: pointer

        property bool moved: false
        property point last: Qt.point(-1, -1)

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: moved ? Qt.ArrowCursor : Qt.BlankCursor
        onPositionChanged: mouse => {
            // The first one is only where the pointer already was
            if (last.x >= 0 && (mouse.x !== last.x || mouse.y !== last.y)) {
                moved = true;
                still.restart();
            }
            last = Qt.point(mouse.x, mouse.y);
        }

        Timer {
            id: still
            interval: 2000
            onTriggered: {
                if (power.hovered)
                    restart();
                else
                    pointer.moved = false;
            }
        }
    }

    component Edge: Text {
        color: Theme.faint
        font.family: Theme.font
        font.pixelSize: 15
    }

    Edge {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: power.verticalCenter
        text: {
            if (Login.failed)
                return "Something went wrong. Try again.";
            if (Login.capsLock)
                return "Caps Lock is on";
            return Login.touchId ? "Touch ID or password" : "Password";
        }
        opacity: !power.shown && (root.resting || Login.capsLock && Login.mode === "idle") ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: 350
            }
        }
    }

    Row {
        id: power

        readonly property bool shown: pointer.moved && Login.mode !== "in"
        readonly property bool hovered: hover.hovered

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 18
        opacity: shown ? 1 : 0
        enabled: shown

        Behavior on opacity {
            NumberAnimation {
                duration: 350
            }
        }

        HoverHandler {
            id: hover
        }

        Repeater {
            model: root.actions

            Edge {
                id: action

                required property var modelData

                // Room around the words makes them easier to click
                leftPadding: 14
                rightPadding: 14
                topPadding: 8
                bottomPadding: 8
                text: modelData[0]
                color: area.containsMouse ? Theme.ink : Theme.faint

                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: Quickshell.execDetached(["systemctl", action.modelData[1]])
                }
            }
        }
    }
}

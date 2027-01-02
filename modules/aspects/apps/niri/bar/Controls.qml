pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Networking
import Quickshell.Services.UPower

// The menu with the Wi-Fi switch, battery, and power modes
Menu {
    id: root

    readonly property var modes: [
        {
            name: "Saver",
            profile: PowerProfile.PowerSaver
        },
        {
            name: "Balanced",
            profile: PowerProfile.Balanced
        },
        // Not every machine has this one. The M1 doesn't.
        ...(PowerProfiles.hasPerformanceProfile ? [
                {
                    name: "Fast",
                    profile: PowerProfile.Performance
                }
            ] : [])]

    Item {
        visible: System.wifi !== null
        width: parent.width
        height: 42

        Label {
            id: wifiTitle

            text: "Wi-Fi"
        }

        Label {
            anchors.top: wifiTitle.bottom
            width: parent.width - 36
            text: System.wifiStatus
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: Theme.quiet
            font.pixelSize: 12
        }

        // Two blocks that trade widths, like a pair of columns
        Row {
            anchors.right: parent.right
            y: 9
            spacing: 2

            Block {
                width: System.wifiOn ? 19 : 5
                height: 14
                color: System.wifiOn ? Theme.ink : Theme.red

                Behavior on width {
                    NumberAnimation {
                        duration: 140
                    }
                }
            }

            Block {
                width: System.wifiOn ? 5 : 19
                height: 14
                color: Theme.low

                Behavior on width {
                    NumberAnimation {
                        duration: 140
                    }
                }
            }
        }

        HoverHandler {
            cursorShape: Qt.PointingHandCursor
        }

        MouseArea {
            anchors.fill: parent
            onClicked: Networking.wifiEnabled = !Networking.wifiEnabled
        }
    }

    Item {
        visible: System.hasBattery
        width: parent.width
        height: 70

        Label {
            y: 2
            text: "Battery"
        }

        Label {
            y: 2
            anchors.right: parent.right
            text: `${System.percent}%`
            font.weight: Font.DemiBold
        }

        Gauge {
            y: 26
            width: parent.width
            height: 6
            value: System.charge
            fill: System.lowBattery ? Theme.red : Theme.ink
        }

        Label {
            y: 40
            text: System.timeLeft
            color: Theme.quiet
            font.pixelSize: 13
        }
    }

    Item {
        width: parent.width
        height: 48

        Label {
            id: awakeTitle

            text: "Keep awake"
        }

        Label {
            anchors.top: awakeTitle.bottom
            width: parent.width - 36
            text: System.stayAwake ? "On" : "Off"
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: Theme.quiet
            font.pixelSize: 12
        }

        Row {
            anchors.right: parent.right
            y: 9
            spacing: 2

            Block {
                width: System.stayAwake ? 19 : 5
                height: 14
                color: System.stayAwake ? Theme.ink : Theme.low

                Behavior on width {
                    NumberAnimation {
                        duration: 140
                    }
                }
            }

            Block {
                width: System.stayAwake ? 5 : 19
                height: 14
                color: Theme.low

                Behavior on width {
                    NumberAnimation {
                        duration: 140
                    }
                }
            }
        }

        HoverHandler {
            cursorShape: Qt.PointingHandCursor
        }

        MouseArea {
            anchors.fill: parent
            onClicked: System.stayAwake = !System.stayAwake
        }
    }

    Row {
        id: segments

        // The chosen mode is a bit wider
        readonly property real unit: (width - spacing * (root.modes.length - 1)) / (root.modes.length + 0.4)

        width: parent.width
        spacing: 2

        Repeater {
            model: root.modes

            Rectangle {
                id: mode

                required property var modelData
                readonly property bool chosen: PowerProfiles.profile === modelData.profile

                width: segments.unit * (chosen ? 1.4 : 1)
                height: 24
                radius: 5
                color: chosen ? Theme.ink : hover.hovered ? Theme.controlHover : Theme.control

                Label {
                    anchors.centerIn: parent
                    text: mode.modelData.name
                    color: mode.chosen ? Theme.paper : Theme.ink
                    font.pixelSize: 12
                    font.weight: mode.chosen ? Font.DemiBold : Font.Normal
                }

                HoverHandler {
                    id: hover

                    cursorShape: Qt.PointingHandCursor
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: PowerProfiles.profile = mode.modelData.profile
                }
            }
        }
    }
}

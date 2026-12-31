pragma ComponentBehavior: Bound

import QtQuick

// The menu with the time, the date, and a calendar
Menu {
    id: root

    // Months from this one
    property int offset: 0

    readonly property date first: new Date(System.now.getFullYear(), System.now.getMonth() + offset, 1)
    readonly property int days: new Date(first.getFullYear(), first.getMonth() + 1, 0).getDate()
    // Empty places before the 1st, with weeks starting on Sunday
    readonly property int lead: first.getDay()

    onOpenChanged: {
        if (open)
            offset = 0;
    }

    Item {
        width: parent.width
        height: 36

        Label {
            id: time

            text: System.time
            font.pixelSize: 18
            font.weight: Font.DemiBold
        }

        Label {
            anchors.right: parent.right
            anchors.baseline: time.baseline
            text: System.date
            color: Theme.quiet
        }
    }

    // The month, with arrows to change it. Clicking the name goes back to this month.
    Item {
        width: parent.width
        height: 30

        Label {
            // Lines up with the numbers below
            x: 8
            anchors.verticalCenter: parent.verticalCenter
            text: root.first.toLocaleDateString(Qt.locale("en_US"), "MMMM yyyy")

            HoverHandler {
                enabled: root.offset !== 0
                cursorShape: Qt.PointingHandCursor
            }

            MouseArea {
                anchors.fill: parent
                onClicked: root.offset = 0
            }
        }

        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Repeater {
                model: [-1, 1]

                Rectangle {
                    id: arrow

                    required property int modelData

                    width: 27
                    height: 24
                    radius: 5
                    color: hover.hovered ? Theme.controlHover : Theme.control

                    // Two strokes that meet at the tip
                    Repeater {
                        model: [-1, 1]

                        Rectangle {
                            required property int modelData

                            x: (arrow.width - width) / 2
                            y: (arrow.height - height) / 2 + modelData * 2
                            width: 6.5
                            height: 1.6
                            radius: 0.8
                            rotation: -45 * modelData * arrow.modelData
                            antialiasing: true
                            color: Theme.ink
                        }
                    }

                    HoverHandler {
                        id: hover

                        cursorShape: Qt.PointingHandCursor
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: root.offset += arrow.modelData
                    }
                }
            }
        }
    }

    Row {
        Repeater {
            model: ["S", "M", "T", "W", "T", "F", "S"]

            Label {
                required property string modelData

                width: 28
                height: 26
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: modelData
                color: Theme.quiet
                font.pixelSize: 12
            }
        }
    }

    Grid {
        columns: 7

        Repeater {
            model: root.lead + root.days

            Item {
                id: cell

                required property int index
                readonly property int day: index - root.lead + 1
                readonly property bool today: root.offset === 0 && day === System.now.getDate()

                width: 28
                height: 26

                Rectangle {
                    anchors.centerIn: parent
                    visible: cell.today
                    width: 26
                    height: 24
                    radius: 5
                    color: Theme.ink
                }

                Label {
                    anchors.centerIn: parent
                    visible: cell.day > 0
                    text: cell.day
                    color: cell.today ? Theme.paper : Theme.ink
                    font.pixelSize: 13
                }
            }
        }
    }
}

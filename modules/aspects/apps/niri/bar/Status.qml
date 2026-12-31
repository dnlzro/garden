pragma ComponentBehavior: Bound

import QtQuick

// The bottom of the bar: a Wi-Fi warning, the battery, the time, and the date
Column {
    id: root

    // The part under the pointer
    property string hovered: ""
    // The parts on screen, with where each one's label goes (from the bottom)
    readonly property var parts: [
        {
            key: "wifi",
            shown: System.wifiDown,
            label: System.wifiOn ? "No Wi-Fi" : "Wi-Fi off",
            warning: true,
            picture: wifi
        },
        {
            key: "battery",
            shown: System.hasBattery,
            label: `${System.percent}%`,
            warning: System.lowBattery,
            picture: battery
        },
        {
            key: "time",
            shown: true,
            label: System.time,
            warning: false,
            picture: time
        },
        {
            key: "date",
            shown: true,
            label: System.date,
            warning: false,
            picture: date
        }
    ].filter(p => p.shown)

    signal clicked

    // The middle of a part, measured up from the bottom of the screen
    function centre(index: int): real {
        const item = repeater.itemAt(index);
        return item ? height - item.y - item.above - item.pictureHeight / 2 : 0;
    }

    width: Theme.lane

    // The areas touch each other, and the last one reaches the screen's edge
    Repeater {
        id: repeater

        model: root.parts.length

        Item {
            id: part

            required property int index
            readonly property var info: root.parts[index]
            readonly property int above: index === 0 ? 9 : 5
            readonly property int below: index === root.parts.length - 1 ? Theme.padding : 5
            readonly property real pictureHeight: loader.height

            width: Theme.lane
            height: above + loader.height + below

            HoverHandler {
                cursorShape: Qt.PointingHandCursor
                onHoveredChanged: {
                    if (hovered)
                        root.hovered = part.info.key;
                    else if (root.hovered === part.info?.key)
                        root.hovered = "";
                }
            }

            MouseArea {
                anchors.fill: parent
                onClicked: root.clicked()
            }

            Loader {
                id: loader

                x: (Theme.lane - Theme.content) / 2
                y: part.above
                sourceComponent: part.info?.picture
            }
        }
    }

    Component {
        id: wifi

        WifiWarning {}
    }

    Component {
        id: battery

        Gauge {
            width: Theme.content
            height: 5
            value: System.charge
            fill: System.lowBattery ? Theme.red : Theme.ink
        }
    }

    Component {
        id: time

        Clock {}
    }

    Component {
        id: date

        DateBars {}
    }
}

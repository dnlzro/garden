pragma ComponentBehavior: Bound

import QtQuick

// One end of the bar: the time and date at the top, or a Wi-Fi warning, the volume,
// and the battery at the bottom
Column {
    id: root

    required property bool atTop
    // Whether the bar is on screen
    required property bool shown

    // The part under the pointer
    property string hovered: ""
    // The parts on screen, with their labels
    readonly property var parts: (atTop ? [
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
        ] : [
            {
                key: "wifi",
                shown: System.wifiDown,
                label: System.wifiOn ? "No Wi-Fi" : "Wi-Fi off",
                warning: true,
                picture: wifi
            },
            {
                key: "volume",
                shown: Sound.available,
                label: Sound.muted ? "Muted" : `${Sound.percent}%`,
                warning: false,
                picture: volume
            },
            {
                key: "battery",
                shown: System.hasBattery,
                label: `${System.percent}%`,
                warning: System.lowBattery,
                picture: battery
            }
        ]).filter(p => p.shown)

    signal clicked

    // The middle of a part, from the top of this
    function centre(index: int): real {
        // Checking the count updates this once the parts exist
        const item = index < repeater.count ? repeater.itemAt(index) : null;
        return item ? item.y + item.above + item.pictureHeight / 2 : 0;
    }

    width: Theme.lane

    // The areas touch each other, and the one at the end reaches the screen's edge
    Repeater {
        id: repeater

        model: root.parts.length

        Item {
            id: part

            required property int index
            readonly property var info: root.parts[index]
            readonly property int above: index > 0 ? 5 : root.atTop ? Theme.padding : 9
            readonly property int below: index < root.parts.length - 1 ? 5 : root.atTop ? 9 : Theme.padding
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
                // Scrolled since the last step
                property real turned: 0

                anchors.fill: parent
                onClicked: root.clicked()
                // Up is louder, even with natural scrolling
                onWheel: wheel => {
                    if (part.info.key !== "volume")
                        return;
                    turned += wheel.inverted ? -wheel.angleDelta.y : wheel.angleDelta.y;
                    // A notch of a mouse wheel is 5%, with config.kdl's scroll-factor
                    const steps = Math.trunc(turned / 36);
                    if (steps === 0)
                        return;
                    turned -= steps * 36;
                    Sound.change(steps / 100);
                }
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
        id: time

        Clock {}
    }

    Component {
        id: date

        DateBars {}
    }

    Component {
        id: wifi

        WifiWarning {}
    }

    Component {
        id: volume

        Volume {
            shown: root.shown
        }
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
}

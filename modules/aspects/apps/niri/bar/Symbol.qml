import QtQuick
import QtQuick.Shapes

// What a level is for, made of the same shapes as the bar. It's exactly as wide as
// it looks, so that the space beside it can be even.
Item {
    id: root

    // volume, microphone, brightness, or keyboard
    required property string kind
    required property real value
    required property bool silent
    readonly property color ink: silent ? Theme.low : Theme.ink

    width: kind === "volume" ? pills.width : kind === "microphone" ? microphone.width : kind === "brightness" ? sun.width : keys.width
    height: 18

    // The bar's own, but only the bar needs to listen to what's playing
    Volume {
        id: pills

        anchors.verticalCenter: parent.verticalCenter
        visible: root.kind === "volume"
        shown: false
    }

    // The rays grow with the level
    Item {
        id: sun

        readonly property real ray: 2 + 2.4 * root.value

        anchors.verticalCenter: parent.verticalCenter
        visible: root.kind === "brightness"
        width: 2 * (5 + ray)
        height: width

        Rectangle {
            anchors.centerIn: parent
            width: 6.4
            height: width
            radius: width / 2
            antialiasing: true
            color: root.ink
        }

        Repeater {
            model: 8

            Item {
                required property int index

                anchors.fill: parent
                rotation: index * 45

                Rectangle {
                    x: (parent.width - width) / 2
                    width: 2
                    height: sun.ray
                    radius: 1
                    antialiasing: true
                    color: root.ink
                }
            }
        }
    }

    // Three rows of keys, with a space bar, that light up with the level
    Item {
        id: keys

        anchors.verticalCenter: parent.verticalCenter
        visible: root.kind === "keyboard"
        width: 22
        height: 16

        Repeater {
            model: 11

            Block {
                required property int index
                readonly property bool space: index === 9

                x: index === 10 ? 18 : index % 4 * 6
                y: Math.floor(index / 4) * 6
                width: space ? 10 : 4
                height: 4
                color: root.silent ? Theme.pale : Qt.tint(Theme.pale, Qt.alpha(Theme.ink, 0.25 + 0.75 * root.value))
            }
        }
    }

    Item {
        id: microphone

        anchors.verticalCenter: parent.verticalCenter
        visible: root.kind === "microphone"
        width: 14
        height: 18

        Rectangle {
            x: 4
            width: 6
            height: 10.5
            radius: 3
            antialiasing: true
            color: root.ink
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: root.ink
                strokeWidth: 2
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                startX: 1
                startY: 8

                PathArc {
                    x: 13
                    y: 8
                    radiusX: 6
                    radiusY: 6
                    direction: PathArc.Counterclockwise
                }
                PathMove {
                    x: 7
                    y: 14
                }
                PathLine {
                    x: 7
                    y: 17
                }
            }
        }
    }
}

import QtQuick

// The label beside a part of the bar while the pointer is on it
Rectangle {
    id: root

    required property string text
    required property bool warning
    required property bool shown

    readonly property int padding: 8

    x: Theme.gap + (shown ? 0 : -4)
    width: glyphs.tightBoundingRect.width / 10 + 2 * padding
    height: 20
    radius: 5
    color: warning ? Theme.red : Theme.ink
    opacity: shown ? 1 : 0
    visible: opacity > 0

    Behavior on opacity {
        NumberAnimation {
            duration: 100
        }
    }
    Behavior on x {
        NumberAnimation {
            duration: 100
        }
    }

    // The visible part of the text, since letters have uneven space around them. Qt
    // rounds this to whole pixels, so measure it at ten times the size.
    TextMetrics {
        id: glyphs

        font.family: label.font.family
        font.features: label.font.features
        font.pixelSize: 10 * label.font.pixelSize
        text: root.text
    }

    Label {
        id: label

        anchors.verticalCenter: parent.verticalCenter
        x: root.padding - glyphs.tightBoundingRect.x / 10
        text: root.text
        color: root.warning ? Theme.redText : Theme.paper
        font.pixelSize: 12
    }
}

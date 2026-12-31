import QtQuick

// The label beside a part of the bar while the pointer is on it
Rectangle {
    id: root

    required property string text
    required property bool warning
    required property bool shown

    x: Theme.gap + (shown ? 0 : -4)
    width: label.implicitWidth + 16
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

    Label {
        id: label

        anchors.centerIn: parent
        text: root.text
        color: root.warning ? Theme.redText : Theme.paper
        font.pixelSize: 12
        font.weight: Font.DemiBold
    }
}

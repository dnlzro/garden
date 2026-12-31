import QtQuick
import QtQuick.Effects

// The card that a menu goes on
Item {
    id: root

    required property bool open
    readonly property int padding: 14
    default property alias content: column.data

    x: Theme.gap + (open ? 0 : -6)
    width: 196 + padding * 2
    height: column.implicitHeight + padding * 2
    opacity: open ? 1 : 0
    visible: opacity > 0
    enabled: open

    Behavior on opacity {
        NumberAnimation {
            duration: 140
        }
    }
    Behavior on x {
        NumberAnimation {
            duration: 140
        }
    }

    RectangularShadow {
        anchors.fill: parent
        radius: Theme.windowRadius
        offset.y: 4
        blur: 18
        color: Theme.shadow
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.windowRadius
        color: Theme.card
        border.color: Theme.cardBorder
        border.width: 1
    }

    // Keeps clicks on the card from closing the menu
    MouseArea {
        anchors.fill: parent
    }

    Column {
        id: column

        x: root.padding
        y: root.padding
        width: 196
    }
}

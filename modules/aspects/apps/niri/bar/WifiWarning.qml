import QtQuick

// Three rising signal bars, hollow because there's no signal
Row {
    id: root

    height: 14
    leftPadding: 3
    spacing: 2

    Repeater {
        model: [5, 9, 14]

        Rectangle {
            required property int modelData

            y: root.height - height
            width: 5
            height: modelData
            radius: 2.5
            color: "transparent"
            border.color: Theme.red
            border.width: 1.5
            antialiasing: true
        }
    }
}

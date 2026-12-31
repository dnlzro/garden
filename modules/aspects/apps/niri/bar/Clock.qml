import QtQuick

// A binary clock. The columns are the digits of HH:MM, and the rows are worth 8,
// 4, 2, and 1.
Grid {
    id: root

    readonly property string digits: System.time.replace(":", "")

    columns: 4
    spacing: 2

    Repeater {
        model: 16

        Block {
            required property int index

            width: 5
            height: 5
            color: Number(root.digits[index % 4]) & (8 >> Math.floor(index / 4)) ? Theme.ink : Theme.pale
        }
    }
}

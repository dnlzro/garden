import QtQuick

// The day of the month in binary: 16, 8, 4, 2, and 1
Row {
    spacing: 2

    Repeater {
        model: 5

        Block {
            required property int index

            width: 3.6
            height: 9
            color: System.now.getDate() & (16 >> index) ? Theme.quiet : Theme.pale
        }
    }
}

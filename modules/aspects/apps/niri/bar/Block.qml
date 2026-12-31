import QtQuick

// The rounded block that everything in the bar is made of
Rectangle {
    radius: Math.min(height <= 5 ? 1.4 : 2.5, width / 2)
    antialiasing: true
}

import QtQuick

Text {
    color: Theme.ink
    font.family: Theme.font
    font.pixelSize: 14
    // Digits of equal width
    font.features: ({
            tnum: 1
        })
    renderType: Text.NativeRendering
}

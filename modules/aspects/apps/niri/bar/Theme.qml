pragma Singleton

import QtQuick
import Quickshell

// Colours and sizes (in logical pixels)
Singleton {
    readonly property color desk: "#cdcdcf"
    readonly property color paper: "#fafafa"
    readonly property color ink: "#494b53"
    // Other columns in the current workspace
    readonly property color mid: "#8c8d94"
    // Columns in other workspaces, and the empty part of gauges
    readonly property color low: "#a3a4aa"
    // Cells that aren't lit
    readonly property color pale: "#b7b8bd"
    readonly property color date: "#666870"
    readonly property color quiet: "#5d5f67"
    readonly property color red: "#ca1243"

    // Unifora comes from Pleasance, so not every machine has it
    readonly property string font: Qt.fontFamilies().includes("Unifora") ? "Unifora" : "sans-serif"

    // The gap and window radius have to match ../config.kdl
    readonly property int gap: 8
    readonly property int windowRadius: 10
    readonly property int screenRadius: 18

    // The bar takes the reserved space, plus the gap beside it
    readonly property int reserved: 32
    readonly property int lane: reserved + gap
    readonly property int padding: 18

    // Everything in the bar fits this width
    readonly property int content: 26
    readonly property int rowHeight: 22
    readonly property int rowGap: 6

    readonly property var curve: [0.2, 0.8, 0.2, 1, 1, 1]
}

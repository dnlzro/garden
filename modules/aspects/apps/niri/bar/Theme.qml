pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Colours and sizes (in logical pixels)
Singleton {
    id: root

    // Follows the system's dark mode, which the core.dark-mode aspect switches at
    // sunrise and sunset
    property bool dark: false

    // Radix's gray scales (https://www.radix-ui.com/colors), where each step has a
    // purpose: 1-2 for backgrounds, 3-5 for controls (normal, hovered, and
    // pressed), 6-8 for borders, 9-10 for solid fills, and 11-12 for text. Except
    // for the desktop, a step does the same job in both scales, so pick colours by
    // step, not by eye.
    readonly property var gray: dark ? ["#111111", "#191919", "#222222", "#2a2a2a", "#313131", "#3a3a3a", "#484848", "#606060", "#6e6e6e", "#7b7b7b", "#b4b4b4", "#eeeeee"] : ["#fcfcfc", "#f9f9f9", "#f0f0f0", "#e8e8e8", "#e0e0e0", "#d9d9d9", "#cecece", "#bbbbbb", "#8d8d8d", "#838383", "#646464", "#202020"]

    function step(n: int): color {
        return gray[n - 1];
    }

    // The desktop and the bar. Windows have to stand out from it without a border.
    // In light mode they're lighter, at step 1. In dark mode the desktop is as dark
    // as the scale goes, so they're at step 2 (see ../../foot/foot.ini).
    readonly property color desk: step(dark ? 1 : 3)
    readonly property color deskHover: step(dark ? 3 : 4)

    // The menu
    readonly property color card: step(2)
    readonly property color cardBorder: step(6)
    readonly property color control: step(3)
    readonly property color controlHover: step(4)

    // Text, and anything that's lit or focused
    readonly property color ink: step(12)
    readonly property color quiet: step(11)
    // On top of ink
    readonly property color paper: step(1)

    // Blocks, from strongest to faintest: other columns in the current workspace,
    // columns in other workspaces, and cells that aren't lit
    readonly property color mid: step(9)
    readonly property color low: step(8)
    readonly property color pale: step(6)

    // Radix's red 9, which is the same in both modes and made for white text
    readonly property color red: "#e5484d"
    readonly property color redText: "white"

    readonly property color shadow: dark ? "#66000000" : "#1f000000"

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

    // The hidden bar's dots for the workspaces, with as much space between them.
    // They start where the curve of the window beside them ends.
    readonly property int dot: 4
    readonly property int dotTop: gap + windowRadius

    readonly property var curve: [0.2, 0.8, 0.2, 1, 1, 1]

    Process {
        running: true
        command: ["sh", "-c", "key=/org/gnome/desktop/interface/color-scheme; dconf read $key; exec dconf watch $key"]

        stdout: SplitParser {
            // dconf also prints the key and empty lines
            onRead: line => {
                if (line.includes("'"))
                    root.dark = line.includes("prefer-dark");
            }
        }
    }
}

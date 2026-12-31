pragma Singleton

import QtQuick
import Quickshell

// The same Radix grays as Niri's bar (see ../../../apps/niri/bar/Theme.qml)
Singleton {
    id: root

    // The dark mode setting, which only the lock screen has. Before someone signs
    // in, there's none to read, so work it out from the sun, like the
    // core.dark-mode aspect does.
    property string system: Quickshell.env("COLOR_SCHEME") ?? ""
    readonly property string latitude: Quickshell.env("LATITUDE") ?? ""
    readonly property string longitude: Quickshell.env("LONGITUDE") ?? ""
    readonly property bool dark: system !== "" ? system.includes("prefer-dark") : latitude === "" || !Sun.isUp(clock.date, Number(latitude), Number(longitude))

    // Has to match the desktop's colour, since the desktop comes next
    readonly property color desk: dark ? "#111111" : "#f0f0f0"
    readonly property color ink: dark ? "#eeeeee" : "#202020"
    readonly property color faint: dark ? "#7b7b7b" : "#838383"
    readonly property color red: "#e5484d"

    // Unifora comes from Pleasance, so not every machine has it
    readonly property string font: Qt.fontFamilies().includes("Unifora") ? "Unifora" : "sans-serif"

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }
}

pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// The time, to the minute
Singleton {
    readonly property date date: clock.date

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    // The clock's timer stops while the machine sleeps, so it would be behind for up
    // to a minute after. Turning it off and on again updates it.
    Process {
        running: true
        // Or else it would outlive a crash
        command: ["setpriv", "--pdeathsig", "TERM", "gdbus", "monitor", "--system", "--dest", "org.freedesktop.login1", "--object-path", "/org/freedesktop/login1"]

        stdout: SplitParser {
            onRead: line => {
                if (!line.includes("PrepareForSleep (false"))
                    return;
                clock.enabled = false;
                clock.enabled = true;
            }
        }
    }
}

pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Services.UPower

// The clock, battery, and Wi-Fi
Singleton {
    id: root

    readonly property date now: clock.date
    readonly property string time: Qt.formatDateTime(now, "HH:mm")
    readonly property string date: now.toLocaleDateString(Qt.locale("en_US"), "ddd, MMM d")

    readonly property var battery: UPower.displayDevice
    readonly property bool hasBattery: battery.ready && battery.isLaptopBattery
    readonly property real charge: battery.percentage
    readonly property bool lowBattery: percent <= 20
    readonly property int percent: Math.round(charge * 100)
    readonly property string timeLeft: {
        switch (battery.state) {
        case UPowerDeviceState.FullyCharged:
            return "Fully charged";
        case UPowerDeviceState.PendingCharge:
            return "Plugged in, not charging";
        case UPowerDeviceState.Charging:
            return battery.timeToFull > 0 ? `${duration(battery.timeToFull)} until full` : "Charging";
        default:
            return battery.timeToEmpty > 0 ? `${duration(battery.timeToEmpty)} left` : "On battery";
        }
    }

    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property bool wifiOn: Networking.wifiEnabled
    readonly property string network: wifi?.networks.values.find(n => n.connected)?.name ?? ""
    readonly property string wifiStatus: {
        if (!wifiOn)
            return "Off";
        if (wifi?.connected)
            return network || "Connected";
        return wifi?.state === ConnectionState.Connecting ? "Connecting…" : "Not connected";
    }
    readonly property bool wifiDown: wifi !== null && !wifi.connected && wifi.state !== ConnectionState.Connecting
    property bool stayAwake: false

    function duration(seconds: real): string {
        const minutes = Math.max(1, Math.round(seconds / 60));
        const h = Math.floor(minutes / 60);
        const m = minutes % 60;
        return [h ? `${h} h` : "", m ? `${m} min` : ""].filter(s => s).join(" ");
    }

    SystemClock {
        id: clock

        precision: SystemClock.Minutes
    }

    // The clock's timer stops while the machine sleeps, so it would be behind for up
    // to a minute after. Turning it off and on again updates it.
    Process {
        running: true
        // Or else it would outlive a crash
        command: ["setpriv", "--pdeathsig", "TERM", "dbus-monitor", "--system", "type='signal',sender='org.freedesktop.login1',interface='org.freedesktop.login1.Manager',member='PrepareForSleep'"]

        stdout: SplitParser {
            // It's true before sleeping, and false after
            onRead: line => {
                if (line.trim() !== "boolean false")
                    return;
                clock.enabled = false;
                clock.enabled = true;
            }
        }
    }

    // Keeps the machine from dimming or sleeping while idle. Holding a flock
    // ensures a crash releases it on its own, and systemd-inhibit lets systemd
    // know too.
    Process {
        running: root.stayAwake
        command: ["setpriv", "--pdeathsig", "TERM", "sh", "-c", "exec flock \"$XDG_RUNTIME_DIR/stay-awake\" setpriv --pdeathsig TERM systemd-inhibit --what=idle --who=\"Keep awake\" --why=\"Turned on in the bar\" sleep infinity"]
    }
}

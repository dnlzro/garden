pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

// The volume, and how loud each range of pitches is in what's playing
Singleton {
    id: root

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property bool available: (sink?.ready ?? false) && sink.audio !== null
    readonly property real volume: available ? sink.audio.volume : 0
    readonly property int percent: Math.round(volume * 100)
    readonly property bool muted: available && sink.audio.muted
    readonly property bool silent: muted || percent === 0

    // How many bars on screen show the levels. Listening takes some power, so it
    // stops when nobody can see it.
    property int viewers: 0
    readonly property bool playing: links.linkGroups.some(l => l.state === PwLinkState.Active)
    readonly property bool listening: available && !silent && playing && viewers > 0

    // Whether there's sound right now, since some apps keep playing silence
    property bool heard: false
    // From bass to treble, from 0 to 1
    signal levels(values: list<real>)

    function change(by: real): void {
        if (!available)
            return;
        sink.audio.muted = false;
        sink.audio.volume = Math.max(0, Math.min(1, Math.round((volume + by) * 100) / 100));
    }

    onListeningChanged: {
        if (!listening)
            heard = false;
    }

    PwNodeLinkTracker {
        id: links

        node: root.sink
    }

    // Quickshell only keeps these up to date while they're tracked
    PwObjectTracker {
        objects: [root.sink, ...links.linkGroups]
    }

    Timer {
        id: silence

        interval: 1500
        onTriggered: root.heard = false
    }

    Process {
        running: root.listening
        command: ["cava", "-p", Quickshell.shellPath("cava.conf")]

        stdout: SplitParser {
            onRead: line => {
                const values = line.split(";").slice(0, 5).map(v => Number(v) / 1000);
                if (values.some(v => v > 0.01)) {
                    root.heard = root.listening;
                    silence.restart();
                }
                if (root.heard)
                    root.levels(values);
            }
        }
    }
}

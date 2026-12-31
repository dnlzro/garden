pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// What the screen shows while someone signs in or unlocks. Greeter.qml and
// Unlocker.qml do the actual checking, and tell this how it went.
Singleton {
    id: root

    // "idle" (including while typing), "checking" and "wrong" for a password,
    // "back" while the time returns, "finger" while the sensor is in use, and
    // "in" once signed in
    property string mode: "idle"
    // What's in the password field
    property string typed: ""
    // Characters in the password that's being checked
    property int held: 0
    readonly property int count: mode === "checking" || mode === "wrong" || (mode === "in" && !byFinger) ? held : typed.length

    // Whether the sensor is waiting for a finger
    property bool touchId: false
    property bool capsLock: false
    property bool failed: false

    readonly property bool editable: mode === "idle" || mode === "wrong" || mode === "back"
    readonly property bool byFinger: finger !== ""

    // How far the colon has turned into the fingerprint, from 0 to 1
    property real open: 0
    // How far the colon's dots have joined into one
    property real merge: count > 0 || mode === "in" || !covered ? 1 : 0
    // The size of that dot
    property real dot: 1
    property bool red: false
    // How wide the colon's dots are (see Glyph.qml)
    readonly property real dotSize: 4.4

    // The lock screen closes in on a dot (see Iris.qml), and fades away as soon as
    // it's unlocked. The login screen doesn't, since there's nothing behind it. It
    // ends up empty instead.
    property bool opens: false
    // How far it has faded away, from 0 to 1
    property real fade: 0
    // How far the hole is open, from 0 to 1
    property real iris: 0
    // How much the dot is filled in, which only changes while the hole is closed
    property real ink: 1
    readonly property bool covered: iris === 0 && ink === 1

    // Sideways, in pixels
    property real shake: 0

    // Whether there might be a sensor to listen to
    property bool sensor: false
    // Whether whoever's checking has said yes
    property bool ready: false
    // "" until the sensor is touched, then "reading", "match", or "no match"
    property string finger: ""

    // Someone entered a password
    signal submitted(password: string)
    // They're in, and the screen is ready for what's next. lock.qml sends this for
    // the lock screen.
    signal done
    // It has faded away
    signal opened

    Behavior on merge {
        NumberAnimation {
            duration: 300
            easing.type: Easing.OutCubic
        }
    }

    function close(): void {
        shutting.restart();
    }

    // Someone's in a hurry
    function finishClosing(): void {
        if (!shutting.running)
            return;
        shutting.stop();
        iris = 0;
        ink = 1;
    }

    function uncover(): void {
        uncovering.restart();
    }

    function edit(text: string): void {
        if (!editable)
            return;
        finishClosing();
        wrong.stop();
        shake = 0;
        red = false;
        failed = false;
        mode = "idle";
        typed = text;
    }

    function submit(): void {
        if (mode !== "idle" || typed === "")
            return;
        const password = typed;
        held = typed.length;
        mode = "checking";
        typed = "";
        submitted(password);
    }

    function accept(): void {
        ready = true;
        // Only the login screen finishes the fingerprint first
        if (finger === "match" && !opens)
            settle();
        else
            enter();
    }

    // The wrong password
    function reject(): void {
        if (mode !== "checking")
            return;
        mode = "wrong";
        wrong.restart();
    }

    // Neither right nor wrong
    function fail(): void {
        finger = "";
        open = 0;
        dot = 1;
        mode = "idle";
        failed = true;
    }

    // What the sensor found
    function sensed(match: bool): void {
        if (mode !== "finger")
            read();
        if (mode !== "finger")
            return;
        finger = match ? "match" : "no match";
        settle();
    }

    // Someone touched the sensor
    function read(): void {
        if (!editable)
            return;
        finishClosing();
        wrong.stop();
        shake = 0;
        red = false;
        finger = "reading";
        mode = "finger";
        opening.restart();
    }

    function forget(): void {
        finger = "";
        mode = "idle";
    }

    // Shows what the sensor found, once the fingerprint is all there
    function settle(): void {
        if (mode !== "finger" || opening.running)
            return;
        if (finger === "match" && ready)
            enter();
        else if (finger === "no match")
            mismatch.restart();
    }

    function enter(): void {
        mismatch.stop();
        folding.stop();
        shake = 0;
        red = false;
        mode = "in";
        if (!opens)
            (byFinger ? closing : leaving).restart();
    }

    // Checking a finger only gives a result at the end, but fprintd tells
    // everyone when there's a finger on it
    Process {
        running: root.sensor
        // Or else it would outlive a crash
        command: ["setpriv", "--pdeathsig", "TERM", "gdbus", "monitor", "--system", "--dest", "net.reactivated.Fprint"]

        stdout: SplitParser {
            onRead: line => {
                if (!line.includes("'finger-present'"))
                    return;
                if (line.includes("'finger-present': <true>")) {
                    if (root.touchId)
                        root.read();
                } else if (root.finger === "reading") {
                    lifted.restart();
                }
            }
        }
    }

    // Lifted too soon for a result
    Timer {
        id: lifted
        interval: 1200
        onTriggered: {
            if (root.finger === "reading")
                folding.restart();
        }
    }

    NumberAnimation {
        id: opening
        target: root
        property: "open"
        to: 1
        duration: root.opens ? 240 : 480
        onFinished: root.settle()
    }

    SequentialAnimation {
        id: folding

        NumberAnimation {
            target: root
            property: "open"
            to: 0
            duration: 500
        }
        ScriptAction {
            script: root.forget()
        }
    }

    component Shake: SequentialAnimation {
        id: shaking
        property real distance: 9

        NumberAnimation {
            target: root
            property: "shake"
            to: -shaking.distance
            duration: 60
        }
        NumberAnimation {
            target: root
            property: "shake"
            to: shaking.distance
            duration: 90
        }
        NumberAnimation {
            target: root
            property: "shake"
            to: -shaking.distance * 0.7
            duration: 90
        }
        NumberAnimation {
            target: root
            property: "shake"
            to: shaking.distance * 0.4
            duration: 90
        }
        NumberAnimation {
            target: root
            property: "shake"
            to: 0
            duration: 70
        }
    }

    // The wrong finger
    SequentialAnimation {
        id: mismatch

        PropertyAction {
            target: root
            property: "red"
            value: true
        }
        Shake {
            distance: 6
        }
        PauseAnimation {
            duration: 350
        }
        // Back to normal before it turns into the colon
        PropertyAction {
            target: root
            property: "red"
            value: false
        }
        PauseAnimation {
            duration: 150
        }
        NumberAnimation {
            target: root
            property: "open"
            to: 0
            duration: 500
        }
        ScriptAction {
            script: root.forget()
        }
    }

    // The wrong password
    SequentialAnimation {
        id: wrong

        PropertyAction {
            target: root
            property: "red"
            value: true
        }
        Shake {}
        PauseAnimation {
            duration: 350
        }
        // Back to normal before the colon returns
        PropertyAction {
            target: root
            property: "red"
            value: false
        }
        PauseAnimation {
            duration: 150
        }
        PropertyAction {
            target: root
            property: "mode"
            value: "back"
        }
        PauseAnimation {
            duration: 250
        }
        PropertyAction {
            target: root
            property: "mode"
            value: "idle"
        }
    }

    // The right finger
    SequentialAnimation {
        id: closing

        NumberAnimation {
            target: root
            property: "open"
            to: 0
            duration: 320
        }
        NumberAnimation {
            target: root
            property: "dot"
            to: 0
            duration: 130
            easing.type: Easing.OutCubic
        }
        ScriptAction {
            script: root.done()
        }
    }

    // The right password
    SequentialAnimation {
        id: leaving

        PauseAnimation {
            duration: 380
        }
        ScriptAction {
            script: root.done()
        }
    }

    SequentialAnimation {
        id: shutting

        NumberAnimation {
            target: root
            property: "iris"
            from: 1
            to: 0
            duration: 420
            // Quick to start, so that it feels immediate
            easing.type: Easing.Bezier
            easing.bezierCurve: [0.25, 0.1, 0.25, 1, 1, 1]
        }
        NumberAnimation {
            target: root
            property: "ink"
            from: 0
            to: 1
            duration: 90
        }
    }

    SequentialAnimation {
        id: uncovering

        NumberAnimation {
            target: root
            property: "fade"
            to: 1
            duration: 140
            easing.type: Easing.OutQuad
        }
        ScriptAction {
            script: root.opened()
        }
    }
}

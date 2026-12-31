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
    property real merge: count > 0 || mode === "in" ? 1 : 0
    // The size of that dot
    property real dot: 1
    property bool red: false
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
    // They're in, and the screen has finished showing it
    signal done

    Behavior on merge {
        NumberAnimation {
            duration: 300
            easing.type: Easing.OutCubic
        }
    }

    function edit(text: string): void {
        if (!editable)
            return;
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
        if (finger === "match")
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
        (byFinger ? closing : leaving).restart();
    }

    // Checking a finger only gives a result at the end, but fprintd tells
    // everyone when there's a finger on it
    Process {
        running: root.sensor
        command: ["gdbus", "monitor", "--system", "--dest", "net.reactivated.Fprint"]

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
        duration: 620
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
        NumberAnimation {
            target: root
            property: "open"
            to: 0
            duration: 500
        }
        ScriptAction {
            script: root.forget()
        }
        PauseAnimation {
            duration: 150
        }
        PropertyAction {
            target: root
            property: "red"
            value: false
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
            duration: 500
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
            property: "red"
            value: false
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
            duration: 430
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
}

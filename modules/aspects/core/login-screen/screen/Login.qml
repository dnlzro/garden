pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Greetd

// Signs in through greetd, and what the screen shows meanwhile.
//
// Touch ID and the password work at the same time. Each login first waits for a
// finger (see ../touch-id.bash). Submitting a password cancels that, and then
// PAM asks for the password.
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

    // A password to send once PAM asks for it
    property string secret: ""
    property bool asked: false
    property bool ready: false
    // "" until the sensor is touched, then "reading", "match", or "no match"
    property string finger: ""

    Behavior on merge {
        NumberAnimation {
            duration: 300
            easing.type: Easing.OutCubic
        }
    }

    function start(): void {
        asked = false;
        ready = false;
        touchId = false;
        Greetd.createSession(Quickshell.env("LOGIN_USER"));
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
        held = typed.length;
        secret = typed;
        mode = "checking";
        typed = "";
        if (asked)
            answer();
        else if (touchId)
            cancelTouchId();
        // Otherwise, one of them is about to be true, and it's sent then
    }

    function answer(): void {
        asked = false;
        const password = secret;
        secret = "";
        Greetd.respond(password);
    }

    function cancelTouchId(): void {
        touchId = false;
        // Waits for the sensor's side to open it, which it already has
        Quickshell.execDetached(["timeout", "1", "sh", "-c", 'printf x > "$CANCEL"']);
    }

    // Someone touched the sensor
    function read(): void {
        if (mode !== "idle" && mode !== "back")
            return;
        wrong.stop();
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
        mode = "in";
        (byFinger ? closing : leaving).restart();
    }

    function launch(): void {
        Greetd.launch(Quickshell.env("LOGIN_COMMAND").split(" "), ["XDG_SESSION_TYPE=wayland", "XDG_SESSION_DESKTOP=niri", "XDG_CURRENT_DESKTOP=niri"], true);
    }

    Component.onCompleted: {
        if (Greetd.available)
            start();
        else
            failed = true;
    }

    Connections {
        function onAuthMessage(message: string, error: bool, responseRequired: bool, echoResponse: bool): void {
            if (responseRequired) {
                root.touchId = false;
                root.asked = true;
                if (root.mode === "checking")
                    root.answer();
                return;
            }

            switch (message.trim()) {
            case "touch-id: ready":
                root.touchId = true;
                // Submitted before the sensor was ready
                if (root.mode === "checking")
                    root.cancelTouchId();
                break;
            case "touch-id: match":
                root.touchId = false;
                if (root.mode !== "finger")
                    root.read();
                root.finger = "match";
                root.settle();
                break;
            case "touch-id: no match":
                if (root.mode !== "finger")
                    root.read();
                if (root.mode === "finger") {
                    root.finger = "no match";
                    root.settle();
                }
                break;
            case "touch-id: stopped":
            case "touch-id: off":
                root.touchId = false;
                break;
            }
        }

        function onReadyToLaunch(): void {
            root.ready = true;
            if (root.finger === "match")
                root.settle();
            else
                root.enter();
        }

        function onAuthFailure(message: string): void {
            root.asked = false;
            root.touchId = false;
            retry.interval = 250;
            retry.restart();
            if (root.mode === "checking") {
                root.mode = "wrong";
                wrong.restart();
            }
        }

        function onError(error: string): void {
            console.warn("greetd:", error);
            // Only about cleaning up after a wrong password
            if (retry.running)
                return;
            root.secret = "";
            root.finger = "";
            root.open = 0;
            root.dot = 1;
            root.mode = "idle";
            root.failed = true;
            retry.interval = 1000;
            retry.restart();
        }

        target: Greetd
    }

    // After a login fails, Quickshell cancels it. It would mistake greetd's reply to
    // that for a successful login if the next one had already started.
    Timer {
        id: retry
        onTriggered: root.start()
    }

    // The sensor only reports to PAM once it has a result, but fprintd tells
    // everyone when there's a finger on it
    Process {
        running: Quickshell.env("CANCEL") !== null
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
            script: root.launch()
        }
    }

    // The right password
    SequentialAnimation {
        id: leaving

        PauseAnimation {
            duration: 380
        }
        ScriptAction {
            script: root.launch()
        }
    }
}

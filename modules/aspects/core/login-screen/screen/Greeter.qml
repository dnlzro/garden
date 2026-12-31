import QtQuick
import Quickshell
import Quickshell.Services.Greetd

// Signs in through greetd.
//
// Touch ID and the password work at the same time. Each login first waits for a
// finger (see ../touch-id.bash). Submitting a password cancels that, and then
// PAM asks for the password.
Scope {
    id: root

    // A password to send once PAM asks for it
    property string secret: ""
    property bool asked: false

    function start(): void {
        asked = false;
        Login.ready = false;
        Login.touchId = false;
        Greetd.createSession(Quickshell.env("LOGIN_USER"));
    }

    function answer(): void {
        asked = false;
        const password = secret;
        secret = "";
        Greetd.respond(password);
    }

    function cancelTouchId(): void {
        Login.touchId = false;
        // Waits for the sensor's side to open it, which it already has
        Quickshell.execDetached(["timeout", "1", "sh", "-c", 'printf x > "$CANCEL"']);
    }

    Component.onCompleted: {
        Login.sensor = true;
        if (Greetd.available)
            start();
        else
            Login.failed = true;
    }

    Connections {
        function onSubmitted(password: string): void {
            root.secret = password;
            if (root.asked)
                root.answer();
            else if (Login.touchId)
                root.cancelTouchId();
            // Otherwise, one of them is about to be true, and it's sent then
        }

        function onDone(): void {
            settle.start();
        }

        target: Login
    }

    // The last frame stays on the display while the desktop starts, so make sure
    // it's the empty one
    Timer {
        id: settle
        interval: 50
        // Keeps running after this, until greetd closes it
        onTriggered: Greetd.launch(Quickshell.env("LOGIN_COMMAND").split(" "), ["XDG_SESSION_TYPE=wayland", "XDG_SESSION_DESKTOP=niri", "XDG_CURRENT_DESKTOP=niri", `LOGIN_DESK=${Theme.desk}`], false)
    }

    Connections {
        function onLaunched(): void {
            // Tells ../_module.nix that it didn't crash
            Quickshell.execDetached(["sh", "-c", 'touch "$XDG_RUNTIME_DIR/signed-in"']);
        }

        function onAuthMessage(message: string, error: bool, responseRequired: bool, echoResponse: bool): void {
            if (responseRequired) {
                Login.touchId = false;
                root.asked = true;
                if (Login.mode === "checking")
                    root.answer();
                return;
            }

            switch (message.trim()) {
            case "touch-id: ready":
                Login.touchId = true;
                // Submitted before the sensor was ready
                if (Login.mode === "checking")
                    root.cancelTouchId();
                break;
            case "touch-id: match":
                Login.touchId = false;
                Login.sensed(true);
                break;
            case "touch-id: no match":
                Login.sensed(false);
                break;
            case "touch-id: stopped":
            case "touch-id: off":
                Login.touchId = false;
                break;
            }
        }

        function onReadyToLaunch(): void {
            Login.accept();
        }

        function onAuthFailure(message: string): void {
            root.asked = false;
            Login.touchId = false;
            retry.interval = 250;
            retry.restart();
            Login.reject();
        }

        function onError(error: string): void {
            console.warn("greetd:", error);
            // Only about cleaning up after a wrong password
            if (retry.running)
                return;
            root.secret = "";
            Login.fail();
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
}

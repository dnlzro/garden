import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam

// Unlocks a session that's already running. PAM checks the password, and fprintd
// checks fingers.
Scope {
    id: root

    property string secret: ""
    // Whether to wait for a finger
    property bool sensing: true
    // The finger that locked the screen might still be on the sensor
    property bool held: Boolean(Quickshell.env("HELD"))
    property int mismatches: 0
    // Checks in a row that ended without a result
    property int errors: 0

    signal unlocked

    Component.onCompleted: Login.sensor = true

    Connections {
        function onSubmitted(password: string): void {
            root.sensing = false;
            root.secret = password;
            if (!pam.start()) {
                root.secret = "";
                root.sensing = true;
                Login.fail();
            }
        }

        function onDone(): void {
            root.unlocked();
        }

        target: Login
    }

    Process {
        running: root.held
        // Gives up after a few seconds, in case nobody noticed the release
        command: ["timeout", "3", "sh", "-c", 'until [ -e "$HELD" ]; do sleep 0.03; done; sleep 0.25']
        onExited: root.held = false
    }

    PamContext {
        id: pam

        config: "lock-screen"

        onPamMessage: {
            if (!responseRequired)
                return;
            const password = root.secret;
            root.secret = "";
            respond(password);
        }
        onCompleted: result => {
            root.secret = "";
            if (result === PamResult.Success) {
                Login.accept();
                return;
            }
            root.sensing = true;
            if (result === PamResult.Error)
                Login.fail();
            else
                Login.reject();
        }
    }

    Process {
        id: verify

        property string result: ""

        // If this crashes, so does the check. Otherwise, it would keep the sensor.
        command: ["setpriv", "--pdeathsig", "TERM", "fprintd-verify", "-f", "any"]
        running: root.sensing && !root.held && !pause.running
        onStarted: result = ""

        stdout: SplitParser {
            onRead: line => {
                if (line === "Verify started!")
                    Login.touchId = root.sensing;
                else if (line.startsWith("Verify result: "))
                    verify.result = line.slice(15);
            }
        }

        onExited: code => {
            const started = Login.touchId;
            Login.touchId = false;
            // Stopped to check a password
            if (!root.sensing)
                return;

            if (code === 0 && result === "verify-match (done)") {
                root.sensing = false;
                Login.sensed(true);
                Login.accept();
                return;
            }

            if (result === "verify-no-match (done)") {
                root.errors = 0;
                root.mismatches++;
                Login.sensed(false);
            } else {
                // Such as when the machine slept, which doesn't count, or when
                // there's no sensor
                root.errors = started ? 0 : root.errors + 1;
            }
            if (root.mismatches >= 3 || root.errors >= 10)
                root.sensing = false;
            else
                pause.restart();
        }
    }

    Timer {
        id: pause
        interval: verify.result === "verify-no-match (done)" ? 50 : 1000
    }
}

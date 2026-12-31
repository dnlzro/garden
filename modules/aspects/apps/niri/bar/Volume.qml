pragma ComponentBehavior: Bound

import QtQuick

// The volume, as five pills. It sets how tall they rest, and what's playing moves
// them around that, from bass on the left to treble on the right.
Item {
    id: root

    // Whether anyone can see it
    required property bool shown

    // How far each pill rests above a dot at full volume, from 0 to 1
    readonly property var shape: [0.45, 0.75, 1, 0.75, 0.45]
    // How far the middle one does now. Even a low volume leaves some room to move.
    property real reach: Sound.silent ? 0 : 1.8 + 7.6 * Math.min(1, Sound.volume)
    // How tall each one is compared to resting
    property var factors: [1, 1, 1, 1, 1]

    width: Theme.content
    height: 13

    Behavior on reach {
        NumberAnimation {
            duration: 180
            easing.type: Easing.OutCubic
        }
    }

    property bool counted: false

    function count(seen: bool): void {
        if (seen === counted)
            return;
        counted = seen;
        Sound.viewers += seen ? 1 : -1;
    }

    onShownChanged: count(shown)
    Component.onCompleted: count(shown)
    Component.onDestruction: count(false)

    Connections {
        function onLevels(values: list<real>): void {
            // Quick to rise and slower to fall, at cava's 30 times a second
            root.factors = root.factors.map((now, i) => {
                const next = 0.45 + Math.min(1, values[i]);
                return now + (next - now) * (next > now ? 0.64 : 0.26);
            });
        }

        function onHeardChanged(): void {
            if (!Sound.heard)
                root.factors = [1, 1, 1, 1, 1];
        }

        target: Sound
    }

    Repeater {
        model: 5

        Rectangle {
            required property int index
            property real factor: root.factors[index]

            // Every pill can go equally far past its resting height, so the short
            // bass one still kicks
            height: width + root.reach * (root.shape[index] * Math.min(1, factor) + 0.6 * Math.max(0, factor - 1))
            width: 3.6
            x: index * 5.6
            y: (root.height - height) / 2
            radius: width / 2
            antialiasing: true
            color: Sound.silent ? Theme.low : Theme.ink

            // Eases back to resting
            Behavior on factor {
                enabled: !Sound.heard

                NumberAnimation {
                    duration: 300
                    easing.type: Easing.OutCubic
                }
            }
            Behavior on color {
                ColorAnimation {
                    duration: 200
                }
            }
        }
    }
}

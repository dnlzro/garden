pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes

// The time's colon, which turns into a fingerprint. Each of its dots is two
// ridges, rolled up. They unroll from their middles out.
Item {
    id: root

    // How far it's unrolled, from 0 to 1
    required property real open
    // How far the dots have joined into one
    required property real merge
    property real dot: 1
    property bool pulsing: false
    property color color

    // From the top left of the fingerprint's 24-unit grid to the colon's dots
    readonly property var dots: [9.6, 9.6, 16.2, 16.2]
    readonly property real unit: width / 24

    // Bézier curves, as a start and then sets of three points
    readonly property var curves: [
        [20.5257, 5.86313, 18.4435, 3.4978, 15.399, 2, 12.0002, 2, 8.60136, 2, 5.55687, 3.4978, 3.47461, 5.86313],
        [13.2694, 21.9999, 10.675, 20.382, 8.94705, 17.5024, 8.94705, 14.2187, 8.94705, 12.5315, 10.3145, 11.164, 12.0007, 11.164, 13.6869, 11.164, 15.0543, 12.5315, 15.0543, 14.2187, 15.0543, 15.9059, 16.4218, 17.2733, 18.108, 17.2733, 19.7942, 17.2733, 21.1616, 15.9059, 21.1616, 14.2187, 21.1616, 9.1571, 17.0602, 5.05469, 12.0017, 5.05469, 6.94319, 5.05469, 2.8418, 9.1571, 2.8418, 14.2187, 2.8418, 15.3469, 2.96806, 16.4455, 3.20021, 17.5045],
        [8.10008, 21.221, 6.71021, 19.2375, 5.89258, 16.8243, 5.89258, 14.2187, 5.89258, 10.8443, 8.6265, 8.10938, 11.9989, 8.10938, 15.3712, 8.10938, 18.1051, 10.8443, 18.1051, 14.2187],
        [18.4359, 20.3118, 18.3259, 20.3179, 18.218, 20.3281, 18.107, 20.3281, 14.7347, 20.3281, 12.0007, 17.5931, 12.0007, 14.2188]
    ]
    readonly property var ridges: curves.map(evenly)

    // Turns curves into points that are the same distance apart
    function evenly(c: var): var {
        const fine = [Qt.point(c[0], c[1])];
        for (let i = 0; i + 7 < c.length; i += 6) {
            for (let s = 1; s <= 40; s++) {
                const t = s / 40;
                const u = 1 - t;
                const at = k => u * u * u * c[i + k] + 3 * u * u * t * c[i + 2 + k] + 3 * u * t * t * c[i + 4 + k] + t * t * t * c[i + 6 + k];
                fine.push(Qt.point(at(0), at(1)));
            }
        }
        const far = [0];
        for (let i = 1; i < fine.length; i++)
            far.push(far[i - 1] + Math.hypot(fine[i].x - fine[i - 1].x, fine[i].y - fine[i - 1].y));
        const count = Math.max(48, Math.ceil(far[far.length - 1] * 3));
        const out = [];
        for (let i = 0, j = 0; i <= count; i++) {
            const want = far[far.length - 1] * i / count;
            while (j < far.length - 2 && far[j + 1] < want)
                j++;
            const f = (want - far[j]) / (far[j + 1] - far[j]);
            out.push(Qt.point(fine[j].x + (fine[j + 1].x - fine[j].x) * f, fine[j].y + (fine[j + 1].y - fine[j].y) * f));
        }
        return out;
    }

    // Goes from 0 to 1 as `open` goes from `from` to `to`
    function ease(from: real, to: real): real {
        const x = Math.max(0, Math.min(1, (open - from) / (to - from)));
        return x < 0.5 ? 4 * x * x * x : 1 - Math.pow(2 - 2 * x, 3) / 2;
    }

    // The dots move into place first, and then most of the unrolling happens
    readonly property real moved: ease(0, 0.7)
    readonly property real length: ease(0.12, 1)

    // The middle part of a ridge, on its way from its dot to where it belongs
    function part(index: int): var {
        const points = ridges[index];
        const last = points.length - 1;
        const at = f => {
            const i = Math.min(last - 1, Math.floor(f * last));
            const t = f * last - i;
            return Qt.point(points[i].x + (points[i + 1].x - points[i].x) * t, points[i].y + (points[i + 1].y - points[i].y) * t);
        };
        const middle = at(0.5);
        const dx = (12 - middle.x) * (1 - moved);
        const dy = (12 + (dots[index] - 12) * (1 - merge) - middle.y) * (1 - moved);
        // A line with no length wouldn't be drawn at all
        const half = Math.max(0.0005, length / 2);
        const from = 0.5 - half;
        const to = 0.5 + half;
        const out = [at(from)];
        for (let i = Math.floor(from * last) + 1; i < to * last; i++)
            out.push(points[i]);
        out.push(at(Math.min(1, to)));
        return out.map(p => Qt.point((p.x + dx) * unit, (p.y + dy) * unit));
    }

    Repeater {
        model: 4

        Shape {
            id: ridge

            required property int index

            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            visible: root.dot > 0

            ShapePath {
                // The colon's dots are heavier than the ridges
                strokeWidth: (2.64 - 0.64 * Math.min(1, root.open * 2)) * root.unit * root.dot
                strokeColor: root.color
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin

                PathPolyline {
                    path: root.part(ridge.index)
                }
            }

            SequentialAnimation on opacity {
                running: root.pulsing
                loops: Animation.Infinite
                onStopped: ridge.opacity = 1

                PauseAnimation {
                    duration: ridge.index * 100
                }
                NumberAnimation {
                    to: 0.45
                    duration: 450
                    easing.type: Easing.InOutSine
                }
                NumberAnimation {
                    to: 1
                    duration: 450
                    easing.type: Easing.InOutSine
                }
                PauseAnimation {
                    duration: 300 - ridge.index * 100
                }
            }
        }
    }
}

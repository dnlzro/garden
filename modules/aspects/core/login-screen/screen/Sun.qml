pragma Singleton

import QtQuick
import Quickshell

// Sunrise and sunset, to within a few minutes
// (https://en.wikipedia.org/wiki/Sunrise_equation)
Singleton {
    function isUp(date: date, latitude: real, longitude: real): bool {
        const rad = Math.PI / 180;
        const days = date.getTime() / 86400000 + 2440587.5 - 2451545;
        const anomaly = (357.5291 + 0.98560028 * days) * rad;
        const centre = 1.9148 * Math.sin(anomaly) + 0.02 * Math.sin(2 * anomaly);
        const ecliptic = anomaly + (centre + 180 + 102.9372) * rad;
        const declination = Math.asin(Math.sin(ecliptic) * Math.sin(23.44 * rad));
        // How far the sun is from its highest point today, in turns. Noon is when
        // `days` plus this is a whole number.
        const equation = 0.0053 * Math.sin(anomaly) - 0.0069 * Math.sin(2 * ecliptic);
        const turns = days + longitude / 360 - equation;
        const hour = (turns - Math.round(turns)) * 2 * Math.PI;
        const lat = latitude * rad;
        const height = Math.asin(Math.sin(lat) * Math.sin(declination) + Math.cos(lat) * Math.cos(declination) * Math.cos(hour));
        // The sun looks higher than it is near the horizon
        return height > -0.833 * rad;
    }
}

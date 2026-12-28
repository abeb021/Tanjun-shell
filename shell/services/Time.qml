pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property int tzIndex: 0
    readonly property var zones: Config.clockZones
    readonly property var zone: {
        const z = zones;
        if (!z || !z.length)
            return { id: Config.localId, label: Config.localLabel };
        const i = Math.max(0, Math.min(z.length - 1, tzIndex));
        return z[i];
    }
    readonly property string tzId: zone.id || Config.localId
    readonly property string tzLabel: zone.label || Config.prettyZone(tzId)

    // 24-hour by default. The pin still wins when it is set, so a 12-hour
    // locale can be overridden one way or the other from config.
    readonly property bool hour12: !!Config.clock.twelveHour

    // Qt's QML JS engine lacks Intl and ignores the options passed to
    // Date.toLocaleTimeString, so it would follow an en_US locale's 12-hour
    // clock even when 24-hour is selected. Read each configured zone's hour
    // through `date` with TZ instead and format it ourselves.
    property var zoneTimes: ({})

    readonly property string time: {
        clock.date;
        hour12;
        zoneTimes;
        return formatTime(tzId);
    }

    // Hour and minute as numbers, so a caller can lay the time out in its own
    // shape. They come out of the same formatter the one-line clock uses, so a
    // zone pin and the 12/24-hour setting cannot disagree between the two.
    readonly property var hhmm: {
        const bits = `${time}`.match(/(\d{1,2}):(\d{2})/);
        if (!bits)
            return { h: 0, m: 0 };
        return { h: Number(bits[1]), m: Number(bits[2]) };
    }

    readonly property string date: Qt.formatDateTime(clock.date, "dddd, d MMMM yyyy")
    readonly property string dateShort: Qt.formatDateTime(clock.date, "dd.MM")
    readonly property date now: clock.date

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Connections {
        target: clock
        function onDateChanged() {
            root.refreshZones();
        }
    }

    onZonesChanged: refreshZones()
    Component.onCompleted: refreshZones()

    function refreshZones() {
        zoneTimer.restart();
    }

    Timer {
        id: zoneTimer
        interval: 20
        repeat: false
        onTriggered: {
            const ids = [];
            const zs = root.zones || [];
            for (let i = 0; i < zs.length; i++) {
                const id = `${zs[i] && zs[i].id ? zs[i].id : ""}`;
                if (id.length && id !== "Local" && ids.indexOf(id) < 0)
                    ids.push(id);
            }
            if (!ids.length) {
                zoneProc.running = false;
                return;
            }
            const cmd = [
                "sh",
                "-c",
                'for z in "$@"; do printf "%s\\t%s\\n" "$z" "$(TZ="$z" date +%H:%M 2>/dev/null)"; done',
                "_"
            ].concat(ids);
            zoneProc.running = false;
            zoneProc.command = cmd;
            Qt.callLater(() => {
                zoneProc.running = true;
            });
        }
    }

    Process {
        id: zoneProc
        running: false
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                const next = {};
                const lines = `${text || ""}`.split("\n");
                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i];
                    const tab = line.indexOf("\t");
                    if (tab <= 0)
                        continue;
                    const id = line.slice(0, tab);
                    const val = line.slice(tab + 1).trim();
                    if (id.length && val.length)
                        next[id] = val;
                }
                root.zoneTimes = next;
            }
        }
    }

    // Qt timers count on a clock that stops while the machine sleeps, so after a
    // suspend or hibernate the next minute tick can land up to a minute late (and
    // hibernate skips whole days). This drift check is the cheap detector: the
    // wall clock jumps while the timer did not. Bouncing `enabled` makes
    // SystemClock reset its target and re-read the time at once.
    function refresh() {
        clock.enabled = false;
        clock.enabled = true;
    }

    property double _lastBeat: Date.now()

    Timer {
        interval: 10000
        repeat: true
        running: true
        onTriggered: {
            const now = Date.now();
            if (now - root._lastBeat > 20000)
                root.refresh();
            root._lastBeat = now;
        }
    }

    function pad2(n) {
        return n < 10 ? `0${n}` : `${n}`;
    }

    function formatClock(hhmm) {
        const bits = `${hhmm || ""}`.match(/(\d{1,2}):(\d{2})/);
        if (!bits)
            return `${hhmm || ""}`;
        let h = Number(bits[1]);
        const m = bits[2];
        if (!root.hour12)
            return `${pad2(h)}:${m}`;
        const suffix = h >= 12 ? "PM" : "AM";
        h = h % 12;
        if (h === 0)
            h = 12;
        return `${pad2(h)}:${m} ${suffix}`;
    }

    function formatTime(tz) {
        const id = `${tz || ""}`;
        if (id.length && id !== "Local" && id !== Config.localId) {
            const zt = root.zoneTimes || {};
            if (zt[id] !== undefined)
                return formatClock(zt[id]);
        }
        // Local time (and the brief startup fallback) comes straight from Qt;
        // its explicit pattern is independent of the system locale.
        return Qt.formatTime(clock.date, root.hour12 ? "hh:mm AP" : "HH:mm");
    }

    function cycle(delta) {
        const n = zones.length;
        if (!n)
            return;
        const step = delta === undefined || delta === 0 ? 1 : (delta > 0 ? 1 : -1);
        tzIndex = (tzIndex + step + n) % n;
    }
}

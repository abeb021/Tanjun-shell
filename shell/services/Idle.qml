pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

Singleton {
    id: root

    readonly property bool watching: true
    property string sleepCmd: ""
    property var pending: []
    property bool logindBlock: false

    readonly property bool restBlocked: Compositor.idleInhibited || logindBlock

    readonly property int dimMin: minsOf(Config.idle.dimMin, 2)
    readonly property int lockMin: minsOf(Config.idle.lockMin, 5)
    readonly property int dpmsMin: minsOf(Config.idle.dpmsMin, 10)
    readonly property int sleepMin: minsOf(Config.idle.sleepMin, 15)
    readonly property int hibernateMin: minsOf(Config.idle.hibernateMin, 30)

    readonly property int dimSec: dimMin * 60
    readonly property int lockSec: lockMin * 60
    readonly property int dpmsSec: dpmsMin * 60
    readonly property int sleepSec: sleepMin * 60
    readonly property int hibernateSec: hibernateMin * 60

    function minsOf(raw, fallback) {
        // An absent pin keeps the default; an explicit 0 means "disabled".
        if (raw === undefined || raw === null || raw === "")
            return fallback;
        const n = Math.round(Number(raw));
        if (!isFinite(n))
            return fallback;
        return Math.max(0, n);
    }

    function clampMin(n, lo, hi) {
        const v = Math.round(Number(n));
        if (!isFinite(v))
            return lo;
        return Math.max(lo, Math.min(hi, v));
    }

    function idleJson() {
        return JSON.stringify({
            dim: dimMin,
            lock: lockMin,
            dpms: dpmsMin,
            sleep: sleepMin,
            hibernate: hibernateMin,
            dimSec: dimSec,
            lockSec: lockSec,
            dpmsSec: dpmsSec,
            sleepSec: sleepSec,
            hibernateSec: hibernateSec
        });
    }

    function applyIdle(raw) {
        let obj = {};
        try {
            obj = JSON.parse(`${raw || ""}`);
        } catch (e) {
            obj = {};
        }
        if (obj.dim !== undefined)
            Config.idle.dimMin = clampMin(obj.dim, 0, 15);
        if (obj.lock !== undefined)
            Config.idle.lockMin = clampMin(obj.lock, 0, 30);
        if (obj.dpms !== undefined)
            Config.idle.dpmsMin = clampMin(obj.dpms, 0, 60);
        if (obj.sleep !== undefined)
            Config.idle.sleepMin = clampMin(obj.sleep, 0, 120);
        if (obj.hibernate !== undefined)
            Config.idle.hibernateMin = clampMin(obj.hibernate, 0, 180);
        Config.writeSparse();
        return idleJson();
    }

    function bump(key, delta) {
        const next = {};
        const cur = {
            dim: dimMin,
            lock: lockMin,
            dpms: dpmsMin,
            sleep: sleepMin,
            hibernate: hibernateMin
        };
        const k = `${key || ""}`;
        if (!(k in cur))
            return idleJson();
        next[k] = cur[k] + Number(delta);
        return applyIdle(JSON.stringify(next));
    }

    function dim() {
        Quickshell.execDetached(["brightnessctl", "-s", "set", "30%"]);
        Quickshell.execDetached(["brightnessctl", "-sd", "rgb:kbd_backlight", "set", "0"]);
    }

    function undim() {
        Quickshell.execDetached(["brightnessctl", "-r"]);
        Quickshell.execDetached(["brightnessctl", "-rd", "rgb:kbd_backlight"]);
    }

    function sleepNow(cmd) {
        if (restBlocked)
            return false;
        Lock.request();
        sleepCmd = cmd;
        sleepWait.restart();
        return true;
    }

    function queueKind(kind) {
        const order = ["dim", "lock", "dpms", "suspend", "hibernate"];
        if (order.indexOf(kind) < 0)
            return;
        if (pending.indexOf(kind) >= 0)
            return;
        const next = pending.slice();
        next.push(kind);
        pending = next;
    }

    function goIdle(kind) {
        queueKind(kind);
        requestCheck();
    }

    function requestCheck() {
        if (!pending.length)
            return;
        if (Compositor.idleInhibited)
            return;
        if (inhibitProc.running)
            return;
        inhibitProc.running = true;
    }

    function runAction(kind) {
        if (kind === "dim") {
            root.dim();
            return true;
        }
        if (kind === "lock") {
            Lock.request();
            return true;
        }
        if (kind === "dpms") {
            Compositor.setDpms(false);
            return true;
        }
        if (kind === "suspend" || kind === "hibernate")
            return root.sleepNow(kind);
        return true;
    }

    function runPending() {
        if (!pending.length)
            return;
        if (restBlocked) {
            // Keep the queue and try again once the inhibitor clears.
            if (!retryTimer.running)
                retryTimer.restart();
            return;
        }
        retryTimer.stop();
        const order = ["dim", "lock", "dpms", "suspend", "hibernate"];
        const queued = pending.slice();
        const hasHibernate = queued.indexOf("hibernate") >= 0;
        let remaining = [];
        for (let i = 0; i < order.length; i++) {
            const k = order[i];
            if (queued.indexOf(k) < 0)
                continue;
            // Hibernate supersedes a queued suspend, and runs after the lock.
            if (k === "suspend" && hasHibernate)
                continue;
            if (restBlocked || !root.runAction(k)) {
                remaining = [];
                for (let j = i; j < order.length; j++) {
                    if (queued.indexOf(order[j]) >= 0)
                        remaining.push(order[j]);
                }
                break;
            }
        }
        pending = remaining;
        if (pending.length && !retryTimer.running)
            retryTimer.restart();
    }

    function onActive() {
        if (pending.length)
            pending = [];
        retryTimer.stop();
    }

    Timer {
        id: sleepWait
        interval: 400
        repeat: false
        onTriggered: {
            if (root.sleepCmd.length) {
                const cmd = root.sleepCmd;
                root.sleepCmd = "";
                Quickshell.execDetached(["systemctl", cmd]);
            }
        }
    }

    Timer {
        id: retryTimer
        interval: 15000
        repeat: false
        onTriggered: {
            if (!root.pending.length)
                return;
            if (Compositor.idleInhibited) {
                retryTimer.restart();
                return;
            }
            root.requestCheck();
        }
    }

    Connections {
        target: Compositor
        function onIdleInhibitedChanged() {
            if (!Compositor.idleInhibited && root.pending.length)
                root.requestCheck();
        }
    }

    Process {
        id: inhibitProc
        // systemd-inhibit prints the table of holders. This used to go through a
        // Python helper that called `loginctl list-inhibitors` — a verb loginctl
        // does not have — so the check silently never saw a single inhibitor.
        command: ["systemd-inhibit", "--list", "--no-pager"]
        running: false
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                root.logindBlock = root.inhibited(text);
                root.runPending();
            }
        }
    }

    // True when any listed inhibitor blocks idle or sleep.
    //
    // Columns are located from the header row rather than by splitting on
    // spaces: WHY is free text, so a reason with spaces in it shifts every
    // column after it when the row is split naively.
    function inhibited(body) {
        const lines = `${body || ""}`.trim().split("\n");
        let whatAt = -1;
        let modeAt = -1;
        let verboseWhat = "";
        for (let i = 0; i < lines.length; i++) {
            const raw = lines[i];
            if (!raw.trim().length)
                continue;
            // Keys and headers are compared on the trimmed line; the table's
            // column offsets are then taken from that same trimmed header so a
            // `line.slice(whatAt, modeAt)` lands on the right characters.
            const line = raw.replace(/\s+$/, "");
            const low = line.trim().toLowerCase();
            const trimAt = line.length - line.trimStart().length;
            // A verbose block (`What:` / `Mode: block`) keeps its own shape, and
            // its keys are indented, so the check runs on the trimmed line.
            if (low.indexOf("what:") === 0) {
                verboseWhat = low.slice(low.indexOf(":") + 1).trim();
                continue;
            }
            if (low.indexOf("mode:") === 0) {
                if (low.slice(low.indexOf(":") + 1).trim().indexOf("block") === 0 && (verboseWhat.indexOf("idle") >= 0 || verboseWhat.indexOf("sleep") >= 0))
                    return true;
                verboseWhat = "";
                continue;
            }
            if (whatAt < 0 && low.indexOf("who") === 0) {
                whatAt = trimAt + low.indexOf("what");
                modeAt = trimAt + low.indexOf("mode");
                continue;
            }
            if (whatAt >= 0 && modeAt >= 0) {
                const what = line.slice(whatAt, modeAt).trim().toLowerCase();
                const mode = line.slice(modeAt).trim().toLowerCase();
                if (mode.indexOf("block") === 0 && (what.indexOf("idle") >= 0 || what.indexOf("sleep") >= 0))
                    return true;
                continue;
            }
            // No header at all (a custom loginctl): fall back to the old shape.
            const parts = line.split(/[\t|]+/).map(s => s.trim()).filter(s => s.length);
            if (parts.length >= 3) {
                const what = parts[parts.length - 3].toLowerCase();
                const mode = parts[parts.length - 1].toLowerCase();
                if (mode === "block" && (what.indexOf("idle") >= 0 || what.indexOf("sleep") >= 0))
                    return true;
            }
        }
        return false;
    }

    IdleMonitor {
        enabled: root.dimMin > 0
        timeout: root.dimMin > 0 ? Math.max(30, root.dimSec) : 30
        onIsIdleChanged: {
            if (isIdle) {
                root.goIdle("dim");
            } else {
                root.onActive();
                root.undim();
            }
        }
    }

    IdleMonitor {
        enabled: root.lockMin > 0
        timeout: root.lockMin > 0 ? Math.max(30, root.lockSec) : 30
        onIsIdleChanged: {
            if (isIdle)
                root.goIdle("lock");
            else
                root.onActive();
        }
    }

    IdleMonitor {
        enabled: root.dpmsMin > 0
        timeout: root.dpmsMin > 0 ? Math.max(30, root.dpmsSec) : 30
        onIsIdleChanged: {
            if (isIdle) {
                root.goIdle("dpms");
            } else {
                root.onActive();
                Compositor.setDpms(true);
            }
        }
    }

    IdleMonitor {
        enabled: root.sleepMin > 0
        timeout: root.sleepMin > 0 ? Math.max(30, root.sleepSec) : 30
        onIsIdleChanged: {
            if (isIdle)
                root.goIdle("suspend");
            else
                root.onActive();
        }
    }

    IdleMonitor {
        enabled: root.hibernateMin > 0
        timeout: root.hibernateMin > 0 ? Math.max(30, root.hibernateSec) : 30
        onIsIdleChanged: {
            if (isIdle)
                root.goIdle("hibernate");
            else
                root.onActive();
        }
    }
}

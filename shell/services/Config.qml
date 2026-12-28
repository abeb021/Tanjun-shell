pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string configHome: Quickshell.env("XDG_CONFIG_HOME") || `${Quickshell.env("HOME")}/.config`
    readonly property string stateHome: Quickshell.env("XDG_STATE_HOME") || `${Quickshell.env("HOME")}/.local/state`
    readonly property string configDir: `${configHome}/tanjun`
    readonly property string stateDir: `${stateHome}/tanjun`
    readonly property string configFile: `${configDir}/config.json`
    readonly property string stateFile: `${stateDir}/state.json`
    readonly property string legacyStateFile: `${configDir}/state.json`

    readonly property alias clock: adapter.clock
    readonly property alias services: adapter.services
    readonly property alias appearance: adapter.appearance
    readonly property alias screens: adapter.screens
    readonly property alias idle: adapter.idle
    readonly property alias theme: adapter.theme
    readonly property alias notifications: adapter.notifications

    readonly property string defaultFontUi: "JetBrains Mono"
    readonly property string defaultFontJp: "Noto Sans CJK JP"
    readonly property string defaultFontIcons: "Symbols Nerd Font"
    readonly property int defaultFontPx: 13
    readonly property string defaultStyle: "chrome"
    readonly property string defaultMotion: "quiet"
    readonly property string defaultBarEdge: "top"

    property string _detectedZone: ""
    readonly property string localId: {
        // Qt's QML JS engine has no Intl, so detect the system zone from the
        // environment or /etc instead of asking DateTimeFormat.
        const envTz = `${Quickshell.env("TZ") || ""}`.trim();
        if (envTz.length)
            return envTz;
        if (_detectedZone.length)
            return _detectedZone;
        return "Local";
    }
    readonly property string localLabel: prettyZone(localId)
    readonly property var clockZones: {
        const z = clock.zones;
        if (z && z.length)
            return z;
        return [{ id: localId, label: localLabel }];
    }

    property bool _rewriting: false
    property bool _loaded: false
    property bool _dirsReady: false
    property bool _writeBusy: false
    property bool _parseError: false
    property var _saved: ({})
    property string _pendingText: ""

    // True once config.json has been read (or found missing). Work that replays
    // persisted state waits for it instead of running on default values.
    readonly property bool loaded: _loaded

    function prettyZone(id) {
        const s = `${id || ""}`;
        if (!s.length)
            return "Local";
        const tail = s.split("/").pop() || s;
        return tail.replace(/_/g, " ");
    }

    function argv(value) {
        if (!value)
            return [];
        if (typeof value === "string")
            return value.length ? [value] : [];
        const out = [];
        for (let i = 0; i < value.length; i++)
            out.push(`${value[i]}`);
        return out;
    }

    function sameArgv(a, b) {
        const x = argv(a);
        const y = argv(b);
        if (x.length !== y.length)
            return false;
        for (let i = 0; i < x.length; i++) {
            if (x[i] !== y[i])
                return false;
        }
        return true;
    }

    function isFlat(obj) {
        if (!obj || typeof obj !== "object")
            return false;
        if (obj.clock || obj.services || obj.theme || obj.appearance || obj.screens || obj.idle)
            return false;
        return obj.zones !== undefined || obj.weatherCity !== undefined || obj.backlight !== undefined || obj.keyboard !== undefined || obj.themeHook !== undefined;
    }

    function applyFlat(obj) {
        if (obj.zones && obj.zones.length)
            clock.zones = obj.zones;
        if (obj.weatherCity !== undefined)
            services.weatherCity = `${obj.weatherCity}`;
        if (obj.backlight !== undefined)
            services.backlight = `${obj.backlight}`;
        if (obj.keyboard !== undefined)
            services.keyboard = `${obj.keyboard}`;
    }

    function plainZones(z) {
        const out = [];
        if (!z)
            return out;
        for (let i = 0; i < z.length; i++) {
            const it = z[i];
            out.push({
                id: `${it.id || ""}`,
                label: `${it.label || prettyZone(it.id)}`
            });
        }
        return out;
    }

    function sparseObject() {
        const out = {};
        const z = plainZones(clock.zones);
        const clk = {};
        if (z.length)
            clk.zones = z;
        // 24-hour is the default, so only a 12-hour choice is worth pinning.
        if (clock.twelveHour)
            clk.twelveHour = true;
        if (Object.keys(clk).length)
            out.clock = clk;
        const svc = {};
        if (services.weatherCity.length)
            svc.weatherCity = services.weatherCity;
        if (services.backlight.length)
            svc.backlight = services.backlight;
        if (services.keyboard.length)
            svc.keyboard = services.keyboard;
        if (services.budsMac.length)
            svc.budsMac = services.budsMac;
        if (services.budsName.length)
            svc.budsName = services.budsName;
        if (Object.keys(svc).length)
            out.services = svc;
        const ap = {};
        if (appearance.fontUi.length && appearance.fontUi !== defaultFontUi)
            ap.fontUi = appearance.fontUi;
        if (appearance.fontJp.length && appearance.fontJp !== defaultFontJp)
            ap.fontJp = appearance.fontJp;
        if (appearance.fontIcons.length && appearance.fontIcons !== defaultFontIcons)
            ap.fontIcons = appearance.fontIcons;
        if (appearance.fontPx > 0 && appearance.fontPx !== defaultFontPx)
            ap.fontPx = appearance.fontPx;
        if (appearance.style.length && appearance.style !== defaultStyle)
            ap.style = appearance.style;
        if (appearance.motion.length && appearance.motion !== defaultMotion)
            ap.motion = appearance.motion;
        if (appearance.motionSpeed > 0 && appearance.motionSpeed !== 100)
            ap.motionSpeed = appearance.motionSpeed;
        if (appearance.barEdge.length && appearance.barEdge !== defaultBarEdge)
            ap.barEdge = appearance.barEdge;
        if (appearance.hoverMenus === false)
            ap.hoverMenus = false;
        if (appearance.glass === false)
            ap.glass = false;
        if (Object.keys(ap).length)
            out.appearance = ap;
        if (theme.sampleWall === false)
            out.theme = { sampleWall: false };
        // DND is a toggle that has to survive a shell restart, so it lives in the
        // config instead of in UiMode's session state.
        if (notifications.dnd)
            out.notifications = { dnd: true };
        const sc = {};
        if (screens.gamma > 0)
            sc.gamma = screens.gamma;
        if (screens.nightAt.length)
            sc.nightAt = screens.nightAt;
        if (screens.dayAt.length)
            sc.dayAt = screens.dayAt;
        if (screens.nightTemp > 0)
            sc.nightTemp = screens.nightTemp;
        if (screens.nightOn === false)
            sc.nightOn = false;
        if (Object.keys(sc).length)
            out.screens = sc;
        const idl = {};
        const idlePin = (raw, def) => {
            if (raw === undefined || raw === null || raw === "")
                return undefined;
            const n = Math.round(Number(raw));
            if (!isFinite(n) || n < 0)
                return undefined;
            // Zero is an explicit "disabled" pin, so it must survive even
            // though the built-in default is a positive number.
            if (n !== 0 && n === def)
                return undefined;
            return n;
        };
        const dimPin = idlePin(idle.dimMin, 2);
        if (dimPin !== undefined)
            idl.dimMin = dimPin;
        const lockPin = idlePin(idle.lockMin, 5);
        if (lockPin !== undefined)
            idl.lockMin = lockPin;
        const dpmsPin = idlePin(idle.dpmsMin, 10);
        if (dpmsPin !== undefined)
            idl.dpmsMin = dpmsPin;
        const sleepPin = idlePin(idle.sleepMin, 15);
        if (sleepPin !== undefined)
            idl.sleepMin = sleepPin;
        const hibPin = idlePin(idle.hibernateMin, 30);
        if (hibPin !== undefined)
            idl.hibernateMin = hibPin;
        if (Object.keys(idl).length)
            out.idle = idl;
        return out;
    }

    function cloneObj(o) {
        if (o === null || typeof o !== "object")
            return o;
        if (Array.isArray(o))
            return JSON.parse(JSON.stringify(o));
        const out = {};
        const keys = Object.keys(o);
        for (let i = 0; i < keys.length; i++) {
            const k = keys[i];
            out[k] = cloneObj(o[k]);
        }
        return out;
    }

    // Keep keys this shell does not know about (including nested ones) so a
    // future pin or another tool's data is not erased by a settings write.
    function mergedSparse(out) {
        const base = root._saved && typeof root._saved === "object" ? cloneObj(root._saved) : {};
        const known = {
            clock: ["zones", "twelveHour"],
            services: ["weatherCity", "backlight", "keyboard", "budsMac", "budsName"],
            appearance: ["fontUi", "fontJp", "fontIcons", "fontPx", "style", "motion", "motionSpeed", "barEdge", "hoverMenus", "glass"],
            screens: ["gamma", "nightAt", "dayAt", "nightTemp", "nightOn"],
            idle: ["dimMin", "lockMin", "dpmsMin", "sleepMin", "hibernateMin"],
            theme: ["sampleWall"],
            notifications: ["dnd"]
        };
        const sections = Object.keys(known);
        for (let i = 0; i < sections.length; i++) {
            const section = sections[i];
            const next = base[section] && typeof base[section] === "object" && !Array.isArray(base[section])
                ? base[section]
                : {};
            const keys = known[section];
            for (let j = 0; j < keys.length; j++)
                delete next[keys[j]];
            const vals = out[section] && typeof out[section] === "object" && !Array.isArray(out[section])
                ? out[section]
                : {};
            const vkeys = Object.keys(vals);
            for (let j = 0; j < vkeys.length; j++)
                next[vkeys[j]] = cloneObj(vals[vkeys[j]]);
            if (Object.keys(next).length)
                base[section] = next;
            else
                delete base[section];
        }
        // Migrated flat keys were moved into their sections above.
        const flat = ["zones", "weatherCity", "backlight", "keyboard", "themeHook"];
        for (let i = 0; i < flat.length; i++)
            delete base[flat[i]];
        return base;
    }

    function flushWrite() {
        if (!_dirsReady || _writeBusy)
            return;
        if (!_pendingText.length) {
            _rewriting = false;
            return;
        }
        const txt = _pendingText;
        _pendingText = "";
        _writeBusy = true;
        _rewriting = true;
        file.setText(txt);
        Qt.callLater(() => {
            root._writeBusy = false;
            if (root._pendingText.length)
                root.flushWrite();
            else
                root._rewriting = false;
        });
    }

    function writeSparse() {
        // Never write before the file has been read at least once: writing from
        // half-initialised defaults clobbers every pin the user has set. A
        // malformed file is likewise left untouched instead of overwritten.
        if (!_loaded || _parseError)
            return;
        _rewriting = true;
        _pendingText = `${JSON.stringify(mergedSparse(sparseObject()), null, 2)}\n`;
        flushWrite();
    }

    function ensureStateDir() {
        if (_dirsReady || mkDirs.running)
            return;
        mkDirs.running = true;
    }

    Process {
        id: mkDirs
        command: ["mkdir", "-p", root.configDir, root.stateDir, `${root.stateDir}/walls`]
        running: true
        onExited: {
            root._dirsReady = true;
            root.flushWrite();
            if (!root._writeBusy && !root._pendingText.length)
                root._rewriting = false;
        }
    }

    Process {
        id: tzDetect
        command: ["sh", "-c", "cat /etc/timezone 2>/dev/null || readlink /etc/localtime 2>/dev/null | sed 's#.*/zoneinfo/##'"]
        running: true
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                const t = `${text || ""}`.trim();
                if (t.length && !t.startsWith("/"))
                    root._detectedZone = t;
            }
        }
    }

    Component.onCompleted: ensureStateDir()

    FileView {
        id: file
        path: root.configFile
        printErrors: false
        atomicWrites: true
        watchChanges: true
        onFileChanged: {
            if (!root._rewriting)
                reload();
        }
        onLoadFailed: root._loaded = true
        onLoaded: {
            root._loaded = true;
            try {
                const raw = JSON.parse(text());
                root._saved = raw && typeof raw === "object" ? raw : {};
                root._parseError = false;
                if (root.isFlat(raw)) {
                    root.applyFlat(raw);
                    root.writeSparse();
                }
            } catch (e) {
                root._parseError = true;
                root._saved = {};
                console.warn("tanjun: config.json is not valid JSON; refusing to overwrite it");
            }
        }
        adapter: JsonAdapter {
            id: adapter

            property JsonObject clock: JsonObject {
                property var zones: []
                property bool twelveHour: false
            }

            property JsonObject services: JsonObject {
                property string weatherCity: ""
                property string backlight: ""
                property string keyboard: ""
                property string budsMac: ""
                property string budsName: ""
            }

            property JsonObject appearance: JsonObject {
                property string fontUi: ""
                property string fontJp: ""
                property string fontIcons: ""
                property int fontPx: 0
                property string style: ""
                property string motion: ""
                property int motionSpeed: 0
                property string barEdge: ""
                property bool hoverMenus: true
                property bool glass: true
            }

            property JsonObject screens: JsonObject {
                property int gamma: 0
                property string nightAt: ""
                property string dayAt: ""
                property int nightTemp: 0
                property bool nightOn: true
            }

            property JsonObject idle: JsonObject {
                // `var` keeps an absent key distinct from an explicit 0, which
                // disables that idle step instead of falling back to default.
                property var dimMin: undefined
                property var lockMin: undefined
                property var dpmsMin: undefined
                property var sleepMin: undefined
                property var hibernateMin: undefined
            }

            property JsonObject theme: JsonObject {
                property bool sampleWall: true
            }

            property JsonObject notifications: JsonObject {
                property bool dnd: false
            }
        }
    }
}

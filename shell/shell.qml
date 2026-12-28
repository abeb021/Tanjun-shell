//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Io
import "services"
import "modules/bar"
import "modules/launcher"
import "modules/osd"
import "modules/notifs"
import "modules/clipboard"
import "modules/overview"
import "modules/settings"
import "modules/lock"
import "modules/polkit"

ShellRoot {
    id: root
    property bool _idle: Idle.watching

    // IPC input guards. The shell accepts strings from local callers, so keep
    // paths and palette ids inside the shapes the rest of the shell expects
    // instead of passing arbitrary values into file loads or exec argv.
    function ipcSlug(value) {
        const s = `${value || ""}`.toLowerCase();
        return /^[a-z0-9_-]{1,64}$/.test(s) ? s : "";
    }

    function ipcWallPath(value) {
        let s = `${value || ""}`;
        if (!s.length || s.length > 4096)
            return "";
        if (/[\u0000-\u001f\u007f]/.test(s))
            return "";
        if (s.startsWith("file://")) {
            s = s.slice(7);
            if (s.startsWith("localhost/"))
                s = s.slice("localhost".length);
            if (!s.startsWith("/"))
                return "";
            try {
                s = decodeURIComponent(s);
            } catch (e) {
                return "";
            }
        } else if (s === "~") {
            s = `${Quickshell.env("HOME") || ""}`;
        } else if (s.startsWith("~/")) {
            s = `${Quickshell.env("HOME") || ""}${s.slice(1)}`;
        }
        if (!s.startsWith("/") || /[\u0000-\u001f\u007f]/.test(s))
            return "";
        const parts = s.split("/");
        const clean = [];
        for (let i = 0; i < parts.length; i++) {
            const part = parts[i];
            if (!part.length || part === ".")
                continue;
            if (part === "..")
                return "";
            clean.push(part);
        }
        return `/${clean.join("/")}`;
    }

    // `Screens` is a lazy QML singleton: nothing else reads it during boot, so
    // its gamma daemon, day/night timer and monitor list would sleep until the
    // screen page was first opened. Wake it here so night light is live from the
    // first second instead of from your first visit to Settings.
    Component.onCompleted: Screens.boot()

    Bar {}
    Osd {}
    Toasts {}
    SessionLock {}
    PolkitAsk {}

    // Kept loaded on purpose: their surfaces stay mapped for the whole session, so
    // the compositor never animates them (see OverlayHost.keepMapped). Anything
    // they run on their own is gated on being open, so this costs memory, not CPU.
    LazyLoader {
        active: true
        Launcher {}
    }

    LazyLoader {
        active: true
        Clipboard {}
    }

    LazyLoader {
        active: true
        Overview {}
    }

    LazyLoader {
        active: true
        Settings {}
    }

    IpcHandler {
        target: "tanjun"

        property bool launcherOpen: UiMode.launcherOpen
        property bool settingsOpen: UiMode.settingsOpen
        property bool clipboardOpen: UiMode.clipboardOpen
        property bool sidebarOpen: UiMode.sidebarOpen
        property bool overviewOpen: UiMode.overviewOpen
        property bool dnd: UiMode.dnd
        property bool settingsReady: UiMode.settingsReady
        property bool overviewReady: UiMode.overviewReady
        property bool clipboardReady: UiMode.clipboardReady
        property bool launcherReady: UiMode.launcherReady
        property bool sidebarReady: UiMode.sidebarReady
        property string popout: UiMode.popout
        property string popoutKeep: UiMode.popoutKeep
        property string settingsPage: SettingsNav.page
        property int settingsRailCount: SettingsNav.railCount
        property int settingsRailH: SettingsNav.railH
        property int settingsScrollY: SettingsNav.scrollY
        property string style: Theme.style
        property string motion: Motion.kind
        property string barEdge: Theme.barEdge
        property int settingsStyleCount: SettingsNav.styleCount
        property int settingsDemoRuns: SettingsNav.demoRuns
        property int settingsToggleGap: SettingsNav.toggleGap
        property int settingsToggleRadius: SettingsNav.toggleRadius
        property bool locked: Lock.locked
        property bool wallsOpen: UiMode.wallsOpen

        function ping(): string {
            return "ok";
        }

        function themeJson(): string {
            return JSON.stringify(Theme.snapshot());
        }

        function configJson(): string {
            return JSON.stringify(Config.sparseObject());
        }

        function settingsPages(): string {
            const rows = SettingsNav.pages;
            const ids = [];
            for (let i = 0; i < rows.length; i++)
                ids.push(rows[i].key);
            return JSON.stringify(ids);
        }

        function openSettingsPage(id: string): void {
            if (`${id || ""}`.length <= 64)
                SettingsNav.openPage(`${id || ""}`);
        }

        function pollJson(): string {
            return TestHooks.pollJson();
        }

        function hostJson(): string {
            return TestHooks.hostJson();
        }

        function hostCaps(): string {
            return TestHooks.hostCaps();
        }

        function settingsCatalog(): string {
            return TestHooks.settingsCatalog();
        }

        function uiMode(): string {
            return TestHooks.uiMode();
        }

        function sidebarJson(): string {
            return TestHooks.sidebarJson();
        }

        function popJson(): string {
            return TestHooks.popJson();
        }

        function snapScale(raw: string): string {
            return JSON.stringify(Screens.snapScale(Number(raw)));
        }

        function sunsetJson(): string {
            return Screens.sunsetJson();
        }

        function setSunset(raw: string): string {
            const s = `${raw || ""}`;
            if (s.length > 4096)
                return Screens.sunsetJson();
            return Screens.applySunset(s);
        }

        function deskJson(): string {
            return Screens.deskJson();
        }

        function setDesk(kind: string): string {
            Screens.setDesk(kind);
            return Screens.deskJson();
        }

        function idleJson(): string {
            return Idle.idleJson();
        }

        function setIdle(raw: string): string {
            const s = `${raw || ""}`;
            if (s.length > 2048)
                return Idle.idleJson();
            return Idle.applyIdle(s);
        }

        function styles(): string {
            return JSON.stringify(Theme.styleKeys());
        }

        function styleJson(): string {
            return JSON.stringify(Theme.styleChrome());
        }

        function setStyle(id: string): string {
            if (`${id || ""}`.length <= 64)
                Theme.setStyle(`${id || ""}`);
            return JSON.stringify(Theme.style);
        }

        function setBarEdge(edge: string): string {
            if (`${edge || ""}`.length <= 32)
                Theme.setBarEdge(`${edge || ""}`);
            return Theme.barEdge;
        }

        function motionStyles(): string {
            return JSON.stringify(Motion.styleKeys());
        }

        function motionJson(): string {
            return JSON.stringify(Motion.snapshot());
        }

        function setMotion(id: string): string {
            if (`${id || ""}`.length <= 32)
                Motion.setMotion(`${id || ""}`);
            return JSON.stringify(Motion.snapshot());
        }

        function setMotionSpeed(raw: string): string {
            Motion.setSpeed(Number(raw));
            return JSON.stringify(Motion.snapshot());
        }

        function setTheme(kind: string, name: string): string {
            const k = root.ipcSlug(kind);
            const n = root.ipcSlug(name);
            // Only the shipped palette shape reaches Theme.setTheme. "wall" is
            // the special derived palette; other ids must be plain slugs.
            if (n === "wall") {
                Theme.setTheme(k.length ? k : "wall", "wall");
            } else if ((k === "dark" || k === "white") && n.length) {
                Theme.setTheme(k, n);
            }
            return JSON.stringify(Theme.snapshot());
        }

        function setWallpaper(path: string): string {
            const p = root.ipcWallPath(path);
            if (!p.length)
                return "";
            Theme.setWallpaper(p);
            return `${path}`;
        }

        function setSampleWall(on: string): string {
            Theme.setSampleWall(on === "true" || on === "1");
            return JSON.stringify(!!Config.theme.sampleWall);
        }

        function openWalls(): void {
            UiMode.openWalls();
        }

        function setWallFolder(path: string): string {
            const p = root.ipcWallPath(path);
            if (p.length)
                UiMode.setWallFolder(p);
            return UiMode.wallFolder;
        }

        function pickWall(path: string): string {
            const p = root.ipcWallPath(path);
            if (!p.length)
                return "";
            UiMode.pickWall(p);
            return `${path}`;
        }

        function toggleLauncher(): void {
            UiMode.toggleLauncher();
        }

        function toggleSidebar(): void {
            UiMode.toggleSidebar();
        }

        function toggleAudio(): void {
            UiMode.togglePopout("audio");
        }

        function toggleNetwork(): void {
            UiMode.togglePopout("network");
        }

        function toggleCalendar(): void {
            UiMode.togglePopout("clock");
        }

        function toggleBattery(): void {
            UiMode.togglePopout("battery");
        }

        function toggleStats(): void {
            UiMode.togglePopout("stats");
        }

        function toggleNotify(): void {
            UiMode.togglePopout("notify");
        }

        function toggleClipboard(): void {
            UiMode.toggleClipboard();
        }

        function toggleSettings(): void {
            UiMode.toggleSettings();
        }

        function toggleOverview(): void {
            Compositor.toggleOverview();
        }

        function confirmOverview(): void {
            UiMode.confirmOverview();
        }

        function toggleDnd(): void {
            UiMode.toggleDnd();
        }

        function closeMenus(): void {
            UiMode.closeMenus();
        }

        function lock(): void {
            Lock.request();
        }

        function unlock(): void {
            // Test-harness escape hatch only: a local IPC caller must not be
            // able to lift a real locked session without PAM authentication.
            if (!Lock.testHost)
                return;
            Lock.unlock();
        }

        function lockJson(): string {
            return TestHooks.lockJson();
        }

        function logout(): void {
            Compositor.exitSession();
        }

        function launcherJson(): string {
            return TestHooks.launcherJson();
        }

        function workspaceJson(): string {
            return TestHooks.workspaceJson();
        }
    }
}

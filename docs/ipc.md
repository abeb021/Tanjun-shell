# IPC

The running shell listens as target `tanjun`. Binds and scripts call this; they do not start a second Quickshell. Interactive use:

```bash
qs ipc call tanjun toggleLauncher
qs ipc call tanjun setTheme dark blood
qs ipc call tanjun openSettingsPage screen
qs ipc prop get tanjun locked
```

Compositor binds use `quickshell ipc --any-display call tanjun <verb>`. Read verbs return strings (JSON for the `*Json` / list verbs).

## Summon and close

| Verb | |
|------|--|
| `toggleLauncher` | App search / rest card |
| `toggleSidebar` | System drawer |
| `toggleAudio` | Audio popout (with per-stream mixer) |
| `toggleNetwork` | Network popout |
| `toggleCalendar` | Calendar/clock popout |
| `toggleBattery` | Battery popout |
| `toggleStats` | Load/stats popout |
| `toggleNotify` | Notifications popout |
| `toggleClipboard` | Clipboard |
| `toggleSettings` | Settings |
| `toggleOverview` | Live window previews |
| `confirmOverview` | Commit the current overview selection |
| `toggleDnd` | Toggle Do Not Disturb (persisted in config) |
| `closeMenus` | Close every popout, drawer, and overlay |

## Settings pages

| Verb | |
|------|--|
| `openSettingsPage(id)` | Open Settings on a page id (`system`, `sound`, `screen`, `battery`, `network`, `bluetooth`, `font`, `clock`, `style`, `color`) |
| `settingsPages()` | JSON array of page ids |

## Appearance, motion, and color

| Verb | |
|------|--|
| `styles()` | JSON array of style ids (`minimal`, `chrome`) |
| `styleJson()` | Current chrome flag snapshot |
| `setStyle(id)` | Set style (`minimal` / `chrome`; legacy aliases normalise) |
| `setBarEdge(edge)` | Set bar edge (`top`, `bottom`, `left`, `right`) |
| `motionStyles()` | JSON array of motion style ids (`instant`, `quiet`, `snappy`, `soft`) |
| `motionJson()` | Current motion snapshot (durations, easing, speed) |
| `setMotion(id)` | Set motion preset |
| `setMotionSpeed(raw)` | Set speed percent (50–200) |
| `setTheme(kind, name)` | Apply a named preset (`dark monochrome`, `dark blood`, `white mocha`, …) or `wall wall`; returns the theme snapshot JSON |
| `setSampleWall(on)` | Set `theme.sampleWall` (`"true"`/`"1"` enables); returns the new boolean as JSON |

## Wallpaper

| Verb | |
|------|--|
| `setWallpaper(path)` | Apply a still/video wallpaper (pull or keep colors according to `theme.sampleWall`) |
| `openWalls()` | Open the sidebar wallpaper picker |
| `setWallFolder(path)` | Set the picker directory; returns the normalised folder |
| `pickWall(path)` | Pick a wallpaper from the picker; returns the path |

## Screens, idle, and night light

| Verb | |
|------|--|
| `snapScale(raw)` | Return the nearest supported scale stop as JSON |
| `sunsetJson()` | Night-light state JSON (`on`, `nightAt`, `dayAt`, `nightTemp`, `path`) |
| `setSunset(raw)` | Apply a JSON object of night-light fields; returns `sunsetJson()` |
| `deskJson()` | Screen desk state JSON (`kind`, `names`, `enabled`, `internal`) |
| `setDesk(kind)` | Set desk kind (`first`, `second`, `extend`); returns `deskJson()` |
| `idleJson()` | Resolved idle minutes and seconds JSON |
| `setIdle(raw)` | Apply a JSON object with `dim`, `lock`, `dpms`, `sleep`, `hibernate` (minutes); returns `idleJson()` |

## Session and lock

| Verb | |
|------|--|
| `lock()` | Lock the session (PAM password/fingerprint) |
| `unlock()` | Drop the lock state without authentication (teardown/tests; normal unlock uses the lock screen) |
| `logout()` | End the session through the compositor (allowed while locked) |
| `lockJson()` | Lock telemetry/test hook |

## Read and test hooks

| Verb | |
|------|--|
| `ping()` | Returns `ok` |
| `themeJson()` | Current theme snapshot JSON (palette, wall, `sampleWall`, `wallDir`) |
| `configJson()` | Sparse config object that would be written to `config.json` |
| `hostJson()` | Host sampler snapshot (CPU, RAM, cores, temp, disk, distro, kernel, hostname, procs, interval, sensors) |
| `pollJson()` | Test hook: which idle polls are active (`host`, `vpn`, `weather`, `mixer`, `backlightMs`, `idleInhibited`) |
| `hostCaps()` | Test hook: host contract/capabilities, wall dir, screen note, PAM dir |
| `settingsCatalog()` | Test hook: Settings search catalog rows |
| `uiMode()` | Test hook: open/ready flags and overlay state |
| `sidebarJson()` | Test hook: drawer open/ready/geometry |
| `popJson()` | Test hook: open popout name |
| `launcherJson()` | Test hook: desktop-entry count/sample |
| `workspaceJson()` | Test hook: workspace occupancy/focus map |

## Properties

Read with `qs ipc prop get tanjun <name>`:

`launcherOpen`, `settingsOpen`, `clipboardOpen`, `sidebarOpen`, `overviewOpen`, `dnd`, `settingsReady`, `overviewReady`, `clipboardReady`, `launcherReady`, `sidebarReady`, `popout`, `popoutKeep`, `settingsPage`, `settingsRailCount`, `settingsRailH`, `settingsScrollY`, `style`, `motion`, `barEdge`, `settingsStyleCount`, `settingsDemoRuns`, `settingsToggleGap`, `settingsToggleRadius`, `locked`, `wallsOpen`.

The `*Json`, `*Caps`, `*Catalog`, `uiMode`, and telemetry properties are script/test hooks for the suite and scripts; they are not a substitute for checking the rendered UI.

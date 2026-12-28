# Changelog

All notable changes to Tanjun. Versions follow the classic `vMAJOR.MINOR` naming used by the shell.

## v3.6 — edges, marks, and audit hardening

### Added
- **Blood palette** (from blood-lang.org): warm ink-black ground, printed crimson, paper ink, muted gold/slate/sage, shipped with matching shell JSON and compositor theme tables; added to Settings, the sidebar, search, and the named-preset cycle.
- Sidebar preset list now scrolls with the mouse wheel on every bar edge via `WheelScroll`, with clamped vertical motion and horizontal delta support.
- Do Not Disturb persists in `config.json` (`notifications.dnd`) across restarts; the clock refreshes after resume.
- Night light on niri via `wl-gammarelay-rs` over `zwlr_gamma_control_v1`, with the shell running the day/night schedule; Hyprland keeps `hyprsunset`.
- Night light applies from boot instead of waiting for the first Settings visit; `Screens` wakes at shell start, waits for `config.json`, clamps temperature to 3000–6500 K, and serialises niri gamma updates.
- `from wall` matugen pipeline (`smart`, `scheme-content`) writes the shell palette plus the Hyprland `wall` theme table or niri `tanjun-colors.kdl`.
- Distro mark in the bar and System page from `os-release`, with a seal fallback; vertical bar stacks CPU over RAM.
- niri file dialogs float at half size; `Mod+H/J/K/L` focus binds; niri keeps lock on `Mod+P` (it rejects duplicate `Mod+L`).
- Hover-intent menus on every bar edge; side bars join their menus without a seam; edge-reaching menus stop their hairline at the menu.
- Minimal and Chrome style names; tick chrome removed from all surfaces.
- Composer theme parity: all eleven dark/white Lua tables now match their shell JSON palettes, including Blood; added `border_primaryAlpha` everywhere.
- Nix modules install all runtime helpers: `python3` with `websocket-client`, `libnotify`, `matugen`, Hyprland `hyprsunset`/`hyprpaper`, niri `swaybg`/`wl-gammarelay-rs`/`xwayland-satellite`; Home Manager respects selected XDG dirs and seeds niri colors.
- `tanjun-paint.py colors` / `paint-colors` writes niri colors only (no kitty reload or wallpaper side effects) for setup and Nix seeding.
- `CHANGELOG.md`, refreshed `README.md`, and complete `TODO.md` audit record.
- Tests for sidebar wheel wiring, autostart idle-daemon ban, reload scripts, removed Face ticks, logout lock ordering, clipboard argv hygiene, palette JSON↔Lua parity, Blood, config example schema, and isolated config handling.

### Changed
- Clipboard copy/decode passes only cliphist row IDs or stdin, never clipboard content on process argv; image detection trusts the cliphist binary marker.
- `OverlayHost` supports explicit `panelItem` and `focusField`, and `KeyPrime.hold()` re-asserts focus; Overview's backdrop dismisses as click-away.
- Notifications arriving while the notification drawer is open are marked seen immediately; OSD and toasts target the focused output.
- Clipboard keeps keyboard focus on its list; Settings targets its card/search field; Polkit clears replies on cancel, Esc, close, and flow changes.
- Idle `0` disables a step end-to-end (config, monitors, sparse persistence); queued idle actions run in priority order `dim → lock → dpms → suspend/hibernate` and defer under inhibitors.
- Backlight discovery uses bounded fallback probes instead of an endless 2 s poll; unavailable backlight shows `—`.
- Font pins apply everywhere: `fontUi` replaces hard-coded UI family overrides, and `fontJp` is used for CJK-bearing text.
- Calendar resets to the current month when opened and follows month rollover; bar VPN state refreshes at startup and from NetworkManager events; Host bar readers are reference-counted.
- `Theme` validates preset kind/name before loading, persisting, or painting; config writes are serialised, preserve unknown/future keys, and refuse to overwrite malformed JSON; calculator rejects huge exponents/long expressions.
- Hyprland autostart no longer launches `hypridle`; three persistent desks configured; transient shell surfaces added to no-anim rules; `Alt+Print` uses active-output hyprshot mode.
- Reload scripts stop both `quickshell` and NixOS `.quickshell-wra` processes, wait for exit, and refuse duplicate launches; `--no-duplicate` used.
- Wallpaper paint is atomic, creates/updates `hyprpaper.conf` safely with control-char rejection, verifies PIDs before signalling, cleans stale PID entries, and syncs Hyprland/niri pointers from either session.
- `setup.sh` installs PAM via `tanjun-pam.py`, fails on bad/non-symlink links, writes stubs atomically without following symlinks, seeds niri colors with the side-effect-free paint mode, installs missing packages, and rejects unknown flags.
- OBS recording helper no longer edits OBS config, explains how to enable WebSocket, and reports a missing `websocket-client` clearly.
- niri host converts millihertz refresh rates to Hz (`60.002`), normalises persisted modes, and debounces workspace/layout refreshes.
- Documentation and key/IPC/config tables aligned with the shell; banned inspiration names removed from tracked files; `config.example.json` defaults corrected; test runner reports skips and never shows score 100 with failures.

### Fixed
- Logout from the lock screen no longer unlocks the session before teardown.
- Lock password field regains focus after a failed PAM attempt.
- PAM source/destination directories and files are permission-checked; both sources are validated before an atomic install; failed installs fail closed.
- Lock-before-sleep retained; clipboard contents no longer visible in `/proc/<pid>/cmdline`.
- Night-light config/schedule sync on both compositors; Hyprland sunset profile written from loaded config.
- Bar hairline stays visible before edge-reaching menus; only the selected bar takes exclusive key focus on multi-monitor setups.
- `Face.qml` tick warnings removed (test suite clean).
- Hyprland live config sync: wrapper, active theme, hyprlock, hyprsunset, hyprpaper, monitors, idle stub, and legacy theme copies aligned with the repo.

## v3.5 — speed and RSS
- Host sampling moves in-process; one long-lived watcher while System/settings are open; delta CPU and stable top lists.
- Overview cards keyed by window id; desk `ListView`; launcher/settings/clipboard/overview unload after close (later superseded by keep-mapped overlays).
- Niri capture debounce; cheaper weather/backlight/clip/audio/launcher/paint/wait helpers.
- GPU Qt Quick restored by removing `QT_QUICK_BACKEND=software` (which leaked into launcher apps via session env import); seal font reduced to two glyphs; notifications capped.
- Helper removals and faster startup paths; reload waits for `Configuration Loaded` in tests.

## v3.4 — test host
- The test suite boots its own Quickshell instance; dead QML fails before IPC.
- `Super+Shift+R` waits for `Configuration Loaded` and logs to `~/.local/state/tanjun/reload.log`.

## v3.3 — leftover audit
- `UiMode` owns exclusive surfaces; `TestHooks` expose poll/hostCaps/settings catalog.
- `HostBase` compositor contract; idle inhibition from clients and logind.
- Palette paint moved to `Wall`; settings catalog on `SettingsNav`.
- PAM installed to `~/.config/tanjun/pam` mode 600, refusing group/world-writable files.

## v3.2 — harden
- Wi-Fi PSK kept off argv; PAM `pam_faillock`; lock before sleep; idle inhibit while media plays.
- Backlight/VPN/Host idle polls gated; overview freeze; Hyprland window scans gated.
- Atomic config/state writes; wallpaper PID tracking; regular `~/.config/background` never clobbered.
- `OverlayHost` shared by popouts, launcher, System; lazy popouts; Settings not preloaded.
- Settings nav and OSD off the menu bus; Font page; Tanjun-owned wallpaper directory.
- Launcher debounce, single clip decode, `/proc` host read, buds config, pollJson tests.
- Snapshot `wallDir`; create state dirs before writes; 32 MiB clip cache; legacy wall fallback.

## v3.1 — settings chrome
- Settings card with marked rail; pages: system, sound, screen, battery, network, bluetooth, font, clock, style, color.
- Scale slider snaps to real stops.
- Minimal and Chrome styles separate from palettes; chrome on every surface (ticks later removed).
- Animation speed slider and Style demo strip.

## v3.0 — host and overlays
- Settings, clipboard, and overview share `OverlayHost` (bar hole, key prime, other-output dismiss).
- Overview talks to `Compositor`; `Super+Tab` lists windows on niri too.
- Mixer and network lists support arrows/hjkl/Enter; polkit dialog and idle live in the shell.
- Mixer hides unplugged ports from PipeWire metadata.

## v2.9 — wallpaper and color
- Picker accepts mp4/webm; `mpvpaper` loops muted on both compositors.
- Lock uses a still frame and pauses video while locked; login restores last still or video.
- Picking a wall can pull colors or keep the current palette; named presets update wallpaper/theme pointers.

## v2.8 — panel host
- Popout overlay leaves the bar clickable.
- `Super+Ctrl` popouts open on the focused screen from their glyph; clicking another output closes them.
- Mixer lists attached devices by name, not empty ports/jack.

## v2.7 — mixer
- Mixer lists sinks and sources; click selects the device.

## v2.6 — host, tray, checks
- Right-click tray app actions; mouse wheel opens app list and moves selection.
- Bar desk clicks via Lua dispatch; widgets talk only to `Compositor`; hosts under `shell/services/comp/`.
- Test runner checks IPC and config.

## v2.5 — niri menus
- Popouts and System click-away/card overlay; Escape closes.
- niri IPC `--any-display`; wallpaper in overview backdrop.

## v2.4 — compositors
- `compositors/hyprland/` and `compositors/niri/`; niri binds, autostart, idle, screens, wallpaper.
- `setup.sh` picker with `--hyprland` / `--niri`.

## v2.3 — lock
- Lock in Quickshell: wallpaper, clock, 単, password, fingerprint.
- Lock binds Super+L (Hyprland), Super+P (both); idle/lid/sleep hooks.

## v2.2 — compositor shipping
- `compositors/hyprland/` + `shell/` layout; `scripts/setup.sh`.
- Settings → screen output/mode/scale/gamma.

## v2.1 — layout polish
- Popout/rest card/settings/drawer each have their own layout.
- Rest card clock/weather/track; popouts grow from icon; OSD/toasts match.

## v2.0 — settings panel
- In-shell settings panel on `Super+Ctrl+,`; fonts UI/Japanese/icons/size; clock/weather/backlight/keyboard pins.
- Color page with From wall + presets; search and `Ctrl+K`.

## v1.9 — polish
- Motion and poll cost; consistent bar/popout/drawer look; dead paths removed.

## v1.8 — color
- Theme rewrites user-owned kitty/hyprlock pointers when present, plus compositor/wallpaper.
- From wall with keep-palette pin; notification actions; wallpaper picker.

## v1.7 — system
- RAM/CPU/processes/network speed; distro/kernel/user; player art.

## v1.6 — launcher
- Rest card (weather/art/transport) and prefixes `=` calc, `;` clipboard, `?` web, `/` act, `@` music.

## v1.5 — config
- `~/.config/tanjun/config.json` sparse pins (omit = default).
- Clock zones, weather, backlight, keyboard, lock/theme pins; last palette in `~/.local/state/tanjun/`.

## v1.4 — system drawer
- Left System drawer; lock/logout/reboot/sleep; mic in mixer; popout motion.

## v1.3 — IPC
- `Super+Ctrl+…` summons for audio/network/calendar/battery/notify/System; scroll/right/middle bar chords; DND bind.

## v1.2 — overview
- `Super+Tab` with live window previews (Hyprland).

## v1.1 — clipboard and launcher
- cliphist image clipboard; launcher arrows/Enter; per-app mixer streams.

## v1.0 — bar
- Quickshell bar with 単 seal, popouts, launcher, notifications/DND, OSD, workspaces, Escape close, named palettes.

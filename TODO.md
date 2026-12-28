# TODO

Current: **v3.6** · Changelog: [CHANGELOG.md](CHANGELOG.md)

## v1.0 — bar

- [x] Quickshell bar (JetBrains, 1px, 単)
- [x] Popouts from bar icons; System from 単
- [x] Launcher: clock / weather / track, then app search
- [x] Notifications, DND, volume / backlight OSD
- [x] Named hand-tuned palettes (now eleven: Monochrome, Obsidian, Gray, Deep Blue, Emerald, Golden Amber, Fiery Sunset, Rose Pink, Blood, Mocha, Macchiato)
- [x] Workspaces on the bar
- [x] Escape closes menus

## v1.1

- [x] Clipboard: cliphist images
- [x] Launcher: arrows, Enter
- [x] Mixer: per-app streams

## v1.2 — overview

- [x] Super+Tab, live window previews (Hyprland)

## v1.3 — ipc

- [x] Super+Ctrl+… for audio, network, calendar, battery, notify, System
- [x] Scroll / right / middle on bar icons
- [x] DND bind in the compositor rice; `scripts/setup.sh` links the checkout and writes stubs

## v1.4 — system

- [x] Left System drawer
- [x] Lock, logout, reboot, sleep
- [x] Mic in the mixer
- [x] Popout motion

## v1.5 — config

- [x] `~/.config/tanjun/config.json`; omit = default
- [x] Clock zones, weather, backlight, keyboard, lock, theme
- [x] Last palette in `~/.local/state/tanjun/`

## v1.6 — launcher

- [x] Rest card: weather, art, transport
- [x] Prefixes: `=` calc, `;` clipboard, `?` web, `/` act, `@` music

## v1.7 — system

- [x] RAM, CPU, processes, net speed
- [x] Distro, kernel, user
- [x] Player with art

## v1.8 — color

- [x] Theme rewrites user-owned kitty/hyprlock pointers when present, plus compositor/wallpaper
- [x] From wall + keep-palette pin so the palette stays
- [x] Notification actions
- [x] Wallpaper picker

## v1.9

- [x] Motion and poll cost
- [x] Same look on bar, popouts, drawer
- [x] Dead paths

## v2.0 — settings

- [x] Settings panel, Super+Ctrl+,
- [x] Fonts: UI, Japanese, icons, size
- [x] Clock, weather, backlight, keyboard
- [x] Color: From wall + presets
- [x] Search, Ctrl+K

## v2.1

- [x] Popout / rest card / settings / drawer each have their own layout
- [x] Rest card: clock, weather, track
- [x] Popouts grow from the icon
- [x] OSD and toasts match

## v2.2

- [x] `compositors/hyprland/` + `shell/`; `scripts/setup.sh`
- [x] Settings → screen: output, mode, scale, gamma

## v2.3 — lock

- [x] Lock in Quickshell (wallpaper, clock, 単, password, fingerprint)
- [x] Lock keys: Super+L (Hyprland), Super+P (Hyprland and niri; niri keeps Mod+L for focus right), idle, sleep

## v2.4 — compositors

- [x] `compositors/hyprland/` and `compositors/niri/`
- [x] niri: binds, autostart, idle, screens, wallpaper
- [x] setup picker; `--hyprland` / `--niri`

## v2.5 — niri menus

- [x] Popouts and System: click-away + card overlay; Escape closes
- [x] niri IPC `--any-display`; wallpaper in overview backdrop

## v2.6

- [x] Right-click tray icons for app actions
- [x] Mouse wheel opens the app list and moves the selection
- [x] Bar clicks switch desks (lua dispatch)
- [x] Widgets call `Compositor` only. Hyprland and niri each implement that API in `shell/services/comp/`. No `if niri` in the bar, launcher, or settings.
- [x] `bash tests/run.sh` — qs ipc + config; score is success

## v2.7 — mixer

- [x] Mixer lists sinks and sources; click picks the device

## v2.8 — panel host

- [x] Popout overlay leaves the bar clickable
- [x] Super+Ctrl popouts open on the focused screen, from that glyph
- [x] Click on another output closes the popout
- [x] Mixer lists attached devices (named HDMI, buds), not empty ports or the analog jack

## v2.9 — wall

- [x] Picker takes mp4 / webm; mpvpaper loops muted on both compositors
- [x] Lock uses a still frame; video pauses while locked
- [x] Login restores the last still or video
- [x] Pick a wall with pull colors, or keep the current palette and change only the wallpaper

## v3.0 — host

- [x] Settings, clipboard, and overview use the same overlay host (bar hole, key prime, other-output dismiss)
- [x] Overview talks to `Compositor` only; Super+Tab lists windows on niri too
- [x] Mixer and net lists take arrows / hjkl / Enter
- [x] Polkit dialog lives in the shell
- [x] Idle (dim / lock / DPMS / sleep) lives in the shell
- [x] Mixer hides unplugged ports from PipeWire, not from nicknames

## v3.1 — settings

- [x] Settings card; rail with a mark
- [x] Pages: system, sound, screen, battery, network, bluetooth, font, clock, style, color
- [x] Scale slider snaps to real stops
- [x] Style page: Minimal and Chrome, apart from palettes
- [x] Chrome on every surface (chips, marked rails, accent outlines); ticks removed

## v3.2 — harden

- [x] Wi-Fi PSK off argv; PAM faillock; lock before sleep; idle inhibit while media plays
- [x] Backlight / VPN / Host idle polls; overview freeze; Hypr windows gated
- [x] Atomic config/state; wallpaper PIDs; no clobber of a real background file
- [x] OverlayHost for popouts, launcher, System; lazy popouts; no Settings preload
- [x] Settings nav and OSD off the menu bus; Font page; Tanjun wall dir
- [x] Launcher debounce; one clip decode; host `/proc`; buds in config; pollJson tests
- [x] Snapshot `wallDir`; mkdir before config write; clip cache 32MiB; WallPick legacy fallback

## v3.3 — leftover audit

- [x] UiMode exclusive surfaces; TestHooks for poll/hostCaps/catalog
- [x] HostBase compositor contract; idle inhibit from clients and logind
- [x] Palette paint in Wall; settings catalog on SettingsNav
- [x] PAM copy to `~/.config/tanjun/pam` (mode 600, refuse group/world writable)

## v3.4 — test host

- [x] Suite boots its own `qs`; dead QML fails before IPC
- [x] Super+Shift+R waits for `Configuration Loaded`; log in `~/.local/state/tanjun/reload.log`

## v3.5 — speed

- [x] Host: one `--watch` helper while System/settings are open; delta CPU; no Repeater rewrite if the top list is unchanged
- [x] Overview cards keyed by window id; desk ListView; Settings/Overview/Clipboard/Launcher unloaded after close (later keep-mapped for all overlays; see below)
- [x] Niri capture + debounce; weather/backlight/clip/audio/launcher/paint/wait-qs cheap paths
- [x] Idle RSS: GPU Qt Quick (removed QT_QUICK_BACKEND=software — it leaked into launcher apps via Hyprland/systemd env import); seal font; cap notifications (overlays later keep-mapped; see below)

## v3.6 — edges and marks

- [x] Hover-intent menus open on every edge: the dwell and its leave grace live in UiMode, driven by the button's own MouseArea (the item-level HoverHandler missed on side bars)
- [x] Side bars join their menus with no seam: the inner rule is cut along Y and the menu span is published on the bar's axis; `reachEdge` no longer shifts a sideways card onto the screen edge
- [x] Vertical bar: the load button stacks cpu over ram at the horizontal sizes
- [x] Distro mark in the bar and the System page: os-release `ID` (then `ID_LIKE`) → a Nerd Font `linux` glyph, seal fallback; literal glyphs in source
- [x] Night light on niri: `wl-gammarelay-rs` over `zwlr_gamma_control_v1`, with the shell running the night/day schedule (hyprsunset still does it on Hyprland); niri autostart + nix module package
- [x] Night light applies from boot, not from the first Settings visit: `Screens` is a lazy QML singleton, so the shell root boots it; the first apply waits for `config.json`, and niri's gamma sets are serialised (a burst used to race and the slowest `busctl` won)
- [x] "From wall" is matugen: one Material You scheme (smart dark/light, scheme-content) writes the shell palette plus the compositor strip (Hyprland table or niri `tanjun-colors.kdl`); presets stay hand-written. ~130 ms cold / ~20 ms cached, ~22 MB peak, against ~180 ms / ~37 MB for the old PIL sampler, which is gone
- [x] Picking a wall is never silent: a missing `swaybg`/`hyprpaper` skips only the image, the palette still applies, and helper stderr reaches the shell log; the nix modules install `matugen` (and `swaybg` on niri) so a fresh install has both
- [x] niri: portal and file-dialog pickers open floating at half size
- [x] niri: `Mod+H/J/K/L` focus binds; lock stays on `Mod+P` (niri rejects the duplicate `Mod+L`)
- [x] Blood palette (blood-lang.org) added as the eleventh preset across shell JSON, compositor theme tables, Settings/search, and theme pointers; companion kitty/hyprlock/hyprlang/hyprland themes synced
- [x] DND persists in `config.json` (`notifications.dnd`) across restarts; clock refreshes after sleep
- [x] Sidebar scrolls with the mouse wheel on every bar edge
- [x] Style names normalised to Minimal and Chrome; tick chrome removed
- [x] Audit hardening — security: logout keeps lock until teardown; lock password refocuses after failure; PAM source/destination permission checks, atomic install, fail-closed `pamDir`; clipboard content off process argv and stricter binary marker; IPC path/palette validation; `unlock` restricted to test host
- [x] Audit hardening — shell: explicit `OverlayHost.panelItem`/`focusField` + `KeyPrime.hold()`; Overview backdrop dismisses; notifications seen while drawer open; focused-screen OSD/toasts; Polkit reply clearing; clipboard/settings focus; calendar month sync; bar hairline, per-screen KeyPrime, VPN event refresh, Host reader refcount; Theme preset validation; night-light boot/config sync and temp clamp; idle `0` disables + queued priority actions; bounded backlight probes; fontUi/fontJp wired; StyleCard preview; sparse config write queue, unknown-key preservation, malformed-file protection; calc exponent/length guard
- [x] Audit hardening — compositors/scripts: no `hypridle` autostart; transient layer rules; persistent desks 1–3; Alt+Print active-output; reload scripts kill plain and NixOS-wrapped Quickshell and refuse duplicates; atomic paint, safe `hyprpaper.conf` creation/rewrite, PID verification/cleanup, cross-compositor pointers, side-effect-free `colors` mode; setup PAM/link/stub/seed/package/flag fixes; OBS helper no longer mutates OBS config; niri refresh-rate Hz conversion and 50 ms debounce
- [x] Audit hardening — Nix/themes/tests/live: complete runtime dependencies (Python + websocket-client, libnotify, Hyprland/niri helpers), XDG-aware HM paths, niri color seed, `nixfmt`; all 11 Lua tables match shell JSON including `border_primaryAlpha`; docs/keys/IPC/config example refreshed; test runner skip/score counts, isolated config tests, parity/regression tests; live config synced (Melbourne clock, buds, idle defaults, Blood pointers/wallpaper/Hyprland stubs, niri output mode, stale PID/state cleanup)

## later — shell-owned motion and glass

From the shell-side motion and glass study (see `.agent/research.md`). All shell-side: no compositor requirement.

- [x] Bar + open popup in one window, one path, per-region input masks — a real joint (`ac7d16f`)
- [x] Bounded popup windows — superseded: the menus are items in the bar window now
- [x] Two-phase growth — not needed: the card is placed inside the bar's own full-output window
- [x] Close duration — kept ours; `Motion.fast` already scales with the speed slider
- [ ] SDF `smin` union shader, `.qsb` built in nix (possible now that the union exists; `Theme.radius` is 1, so it is a style decision)
- [x] Frosted surfaces: translucent tint (`Theme.glassSurface` / `glassAlpha`) + compositor layer `blur`/`ignore_alpha` for `tanjun-bar` and `tanjun-sidebar` in the repo's Hyprland rules — Appearance → Material
- [x] Hover-intent popouts with a grace timer — Appearance → Hover
- [x] Keep-map the remaining full-screen overlays so nothing remaps (costs ~30–40 MB idle RSS: 195 → 227 at startup, 236 once settings pages are visited; revert the four `LazyLoader active: true` lines if the budget matters more)
- [ ] Host/content split for the big overlays: always-mapped window, body unloaded while closed (would give keep-mapped without the RSS cost)

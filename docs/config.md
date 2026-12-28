# Config

Pins live in `~/.config/tanjun/config.json`. Copy [config.example.json](../config.example.json) to start; omit a key and its built-in default stays. Settings writes the same sparse file. The only reset is the Font page's **RESET** button, which returns `fontUi`, `fontJp`, `fontIcons`, and `fontPx` to defaults; there is no global reset for the other pins.

## Pins

| Pin | Default | Meaning |
|-----|---------|---------|
| `clock.zones` | local zone | List of extra clocks: `{ "id": "<IANA zone>", "label": "<bar label>" }` |
| `clock.twelveHour` | `false` | Use 12-hour instead of 24-hour clock |
| `services.weatherCity` | `""` | City sent to [wttr.in](https://wttr.in) for the rest card's weather (`https://wttr.in/<city>?format=%c+%t`); empty lets wttr.in use its default |
| `services.backlight` | `""` | Backlight device name under `/sys/class/backlight`; empty auto-discovers the first readable device |
| `services.keyboard` | `""` | Keyboard device name used by Hyprland layout cycling; empty uses the main keyboard discovered from `hyprctl` (niri cycles its own layout) |
| `services.budsMac` | `""` | Bluetooth MAC address toggled by `Super+B` and `scripts/bluetooth.sh` |
| `services.budsName` | `""` | Display name for the `Super+B` notification; falls back to `buds` |
| `appearance.fontUi` | `"JetBrains Mono"` | UI font family (from `fc-list`) |
| `appearance.fontJp` | `"Noto Sans CJK JP"` | Japanese/CJK font family |
| `appearance.fontIcons` | `"Symbols Nerd Font"` | Nerd Font icon family |
| `appearance.fontPx` | `13` | UI font size in pixels (Font page range 6–64; `0` or omitted uses the default) |
| `appearance.style` | `"chrome"` | `chrome` (chips, marked rails, accent outlines, pips) or `minimal` (quiet 1px hairlines) |
| `appearance.motion` | `"quiet"` | `quiet`, `instant`, `snappy`, or `soft` |
| `appearance.motionSpeed` | `100` | Animation speed in percent, 50–200 |
| `appearance.barEdge` | `"top"` | Bar edge: `top`, `bottom`, `left`, or `right` |
| `appearance.hoverMenus` | `true` | Resting on a bar button opens its menu; leaving closes it again |
| `appearance.glass` | `true` | Frosted translucent surfaces (compositor layer blur on Hyprland) |
| `theme.sampleWall` | `true` | Picking a wallpaper pulls colors from it; `false` keeps the current palette |
| `screens.gamma` | `0` | Numeric screen gamma pin kept for config compatibility; night light uses `screens.night*` / `dayAt` |
| `screens.nightAt` | `"21:00"` | Start of the warm night-light window (`HH:MM`) |
| `screens.dayAt` | `"5:30"` | Start of the identity/daylight window (`HH:MM`) |
| `screens.nightTemp` | `5500` | Night-light color temperature in Kelvin (Settings clamps 3000–6500) |
| `screens.nightOn` | `true` | Enable night light |
| `idle.dimMin` | `2` | Minutes until screen dims (`0` disables the step) |
| `idle.lockMin` | `5` | Minutes until session locks (`0` disables the step) |
| `idle.dpmsMin` | `10` | Minutes until DPMS/screen off (`0` disables the step) |
| `idle.sleepMin` | `15` | Minutes until suspend (`0` disables the step) |
| `idle.hibernateMin` | `30` | Minutes until hibernate (`0` disables the step) |
| `notifications.dnd` | `false` | Do Not Disturb; persisted across restarts |

Weather uses wttr.in and is fetched only while the launcher is open. DND is toggled by right-clicking the bell on the bar, and from the sidebar, the launcher's `/` do-not-disturb action, and the notifications popout DND chip.

## Settings pages

The Settings panel has ten pages: `system`, `sound`, `screen`, `battery`, `network`, `bluetooth`, `font`, `clock`, `style`, and `color`. `Super+Ctrl+,` opens it.

Screens live in Settings → screen: `FIRST` is the laptop panel, `SECOND` the external output, `EXTEND` both. If `SECOND` is active and the external output is unplugged, the shell turns the laptop panel back on for the rest of the session; the saved compositor pin is kept, so plugging the external back in restores `SECOND` on the next start.

## Style

Style lives in Settings → Style. `chrome` (default, shown as **Chrome**) adds chips, marked rails, accent borders, and pips; `minimal` (shown as **Minimal**) drops to quiet 1px hairlines. Palettes are untouched by either style.

Animation has four presets (`instant`, `quiet`, `snappy`, `soft`) and a demo strip under them that replays the current preset, so the speed of a popout, a panel, and a toast is visible before you commit to it. `motionSpeed` scales all preset durations.

## Color and wallpaper

Named skins are JSON under `shell/themes/` (Monochrome, Obsidian, Gray, Deep Blue, Emerald, Golden Amber, Fiery Sunset, Rose Pink, Blood, Mocha, Macchiato) with matching compositor color tables under `compositors/hyprland/themes/`, and stay hand-tuned. **From wall** runs [`matugen`](https://github.com/InioX/matugen) on the current wallpaper: it derives the shell palette and the compositor strip (Hyprland `wall` theme table or niri `tanjun-colors.kdl`) from the same Material You scheme, choosing dark or light from the image. **Pull colors** retints when you pick a wallpaper; **keep palette** changes only the wallpaper, so a new paper cannot jump the rice.

Named presets update the shell and compositor and also rewrite the include/source pointers in `~/.config/kitty/kitty.conf` (`themes/<kind>/<name>.conf`) and `~/.config/hypr/hyprlock.conf` (`hyprlockThemes/<kind>/<name>.conf`) when those configs exist. Companion kitty/hyprlock theme files are user-owned and are not shipped in this repo, so the rewrite only takes effect if you keep matching theme files there. Wallpaper painting writes or updates `~/.config/hypr/hyprpaper.conf` and the `~/.config/background` symlink; an existing regular background file is never clobbered.

The matugen config lives in `matugen/` (`config.toml` for Hyprland, `config-niri.toml` for niri) and writes `~/.local/state/tanjun/palette.json`; the compositor outputs are `~/.config/hypr/hyprland/themes/wall/wall.lua` on Hyprland and `~/.config/niri/tanjun-colors.kdl` on niri. Presets never go through matugen.

Wallpaper is still or video. The picker walks directories; Tanjun's own wall directory is `~/.local/state/tanjun/walls`, with the legacy `~/.config/hypr/assets/wallpapers` read as a fallback. Selecting a named preset looks for a matching `<name>.*` wallpaper there; if none exists, the current wallpaper stays.

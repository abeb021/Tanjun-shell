# Keys

Compositor binds live in `compositors/hyprland/modules/binds.lua` and `compositors/niri/config/keybinds.kdl`. `scripts/setup.sh` links the checkout and writes the compositor stub; it does not generate binds or autostart. The shell also listens on the bar.

`Super` is `Mod` on niri. Most binds are shared; differences are called out below.

## Compositor

| Bind | Action |
|------|--------|
| Super+A | Launcher |
| Super+Tab | Overview (Hyprland and niri) |
| Super+1..0 | Focus desk / workspace 1–10 |
| Super+Shift+1..0 | Move window to desk / workspace 1–10 |
| Super+Q | kitty |
| Super+E | yazi in kitty, floating at 70% (both compositors) |
| Super+V | Clipboard |
| Super+Shift+V | Clear clipboard history (`cliphist wipe` + notification) |
| Super+C | Close window |
| Super+R | Toggle floating |
| Super+F | Fullscreen mode 1 / maximize (Hyprland); toggle fullscreen window (niri) |
| Super+F11 | Toggle fullscreen (Hyprland only) |
| Super+Shift+F | Maximize window to edges (niri only) |
| Super+M | Maximize column (niri only) |
| Super+G | Toggle group (Hyprland only) |
| Alt+Tab | Next window in group (Hyprland only) |
| Super+B | Pair / toggle the buds configured by `services.budsMac` |
| Super+P | Lock (Hyprland and niri) |
| Super+L | Lock (Hyprland only; niri uses `Mod+L` for focus right) |
| Super+O | Logout (allowed while locked) |
| Close lid | Lock (`switch:on:Lid Switch` on Hyprland; `lid-close` in niri input) |
| Super+Ctrl+, | Settings |
| Super+Ctrl+A | Audio popout |
| Super+Ctrl+W | Network popout |
| Super+Ctrl+C | Calendar popout |
| Super+Ctrl+B | Battery popout |
| Super+Ctrl+N | Notifications popout |
| Super+Ctrl+S | System drawer |
| Super+Ctrl+D | Toggle Do Not Disturb |
| Super+Shift+R | Reload shell (Hyprland also reloads compositor; niri reloads on config save) |
| Super+Space | Cycle keyboard layout (`caps:escape,grp:win_space_toggle` xkb option) |
| Super+arrows | Focus in direction (Hyprland); focus column/window (niri) |
| Super+H J K L | Focus left/right/up/down (niri only) |
| Super+Shift+arrows | Resize window (Hyprland, 30 px steps); resize column/window (niri, 30 px steps) |
| Super+left/right drag | Move / resize window (Hyprland `mouse:272`/`mouse:273`) |
| Print | Region screenshot (`hyprshot -m region` / niri `screenshot`) |
| Super+Shift+S | Region screenshot (`hyprshot -m region` / niri `screenshot`) |
| Super+Print | Window screenshot (`hyprshot -m window` / niri `screenshot-window`) |
| Alt+Print | Active-output screenshot (`hyprshot -m output -m active` / niri `screenshot-screen`) |
| Media Play/Next/Previous | `playerctl play-pause` / `next` / `previous` (allowed while locked) |
| Media volume up/down/mute | `wpctl` 5% steps / toggle mute (allowed while locked) |
| Brightness up/down | `brightnessctl -e set 5%` steps (allowed while locked) |

## Bar

Left click opens the button's panel or runs its action. Resting on a menu button (420 ms) opens its menu; a hover-opened menu closes 340 ms after leaving the button and card, while a clicked menu stays put. Right, middle, and wheel do the extra verb per button:

| Button | Left | Rest | Right | Middle | Wheel |
|--------|------|------|-------|--------|-------|
| Mark / 単 | Toggle System drawer | — | — | — | — |
| Workspaces | Focus desk | — | Move focused window to desk | — | Cycle desks |
| Clock | Toggle calendar popout | Open popout | Cycle clock zone | First clock zone | Cycle clock zone |
| Load | Toggle stats popout | Open popout | — | — | — |
| Audio | Toggle audio popout | Open popout | Mute | Play/pause media | Volume ±5% |
| Network | Toggle network popout | Open popout | Toggle Wi-Fi | — | — |
| Battery | Toggle battery popout | Open popout | — | — | Brightness ±5% |
| Notifications | Toggle notifications popout | Open popout | Toggle DND | Clear notifications | — |
| Layout | Cycle keyboard layout | — | Cycle keyboard layout | — | Cycle keyboard layout |
| Tray item | Activate (or menu) | — | Menu (or secondary action) | Secondary action | Tray scroll |
| System drawer | Focus a meter/control | — | — | — | Scroll drawer (`WheelScroll`) |

## Launcher prefixes

Empty query is the rest card (clock, weather, track). Type to search apps, or use:

| Prefix | Mode |
|--------|------|
| `=` | Calculator (safe arithmetic; Enter copies the result) |
| `;` | Clipboard history search (`cliphist`; Enter copies) |
| `?` | Web: open a URL/domain or DuckDuckGo search |
| `/` | Actions: lock, logout, reboot, shutdown, Do Not Disturb, clipboard, System, Settings |
| `@` | Music: play/pause, next, previous, or Spotify search |

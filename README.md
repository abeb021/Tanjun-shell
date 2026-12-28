<div align="center">

**単 Tanjun**

単純 — simple in structure, unmixed.

One [Quickshell](https://quickshell.outfoxxed.me) process. Hyprland or niri; the shell does not care.

### **[▶ Demo](docs/demo.webm)  -  [What you get](#what-you-get)  -  [Keys](#keys)  -  [Install](#install)  -  [Manual](#manual)  -  [Changelog](CHANGELOG.md)**

</div>

| | |
|---|---|
| ![Launcher](docs/launcher.webp) | ![System drawer](docs/system.webp) |
| ![Settings](docs/settings.webp) | ![Calendar](docs/calendar.webp) |

## What you get

- **Quiet bar** — the distro mark (falls back to 単), desks, clock, load, a few glyphs. Click or rest on a glyph to open its panel, not a terminal.
- **Launcher** — rest card (clock, weather, track) until you type. Prefixes: `=` calc, `;` clipboard, `?` web, `/` actions, `@` music; no prefix searches apps.
- **Overview** — live window previews. `Super+Tab` on Hyprland and niri.
- **System drawer** — host CPU/RAM meters and top processes, network state and rates, audio/mic/light/battery meters, DND, power actions, and skins. Per-stream mixing lives in the audio popout; Bluetooth and VPN controls live in their popouts and Settings.
- **Settings** — rail, live JSON pins, font picker, search. `Super+Ctrl+,`. Pages: system, sound, screen, battery, network, bluetooth, font, clock, style, color.
- **Color** — eleven hand-tuned skins (Monochrome, Obsidian, Gray, Deep Blue, Emerald, Golden Amber, Fiery Sunset, Rose Pink, Blood, Mocha, Macchiato), or **From wall**: matugen derives the palette from the wallpaper (Material You, smart dark/light). Keep the palette so a new wall cannot jump the rice. Named presets update the shell and compositor; `tanjun-paint.py` also rewrites the kitty/hyprlock theme pointers in your own config when those files exist (companion themes are not shipped).
- **Idle and lock** — dim, lock, DPMS, sleep in-shell. Fingerprint if PAM has it. `Super+P` on both compositors; Hyprland also binds `Super+L` (niri reserves `Mod+L` for focus right).
- **Night light** — on/off, temperature, and a night/day schedule. hyprsunset on Hyprland, wl-gammarelay-rs on niri (the nix modules install it).
- **Wallpaper** — still or video. Lock uses a still frame.
- **Hardened** — session lock stays through logout; PAM sources and destinations are permission-checked and installed atomically; clipboard content never rides process argv; IPC palette/path inputs are validated; config writes are queued, atomic, preserve unknown keys, and never overwrite malformed JSON.

## Keys

Compositor binds live in `compositors/` (`hyprland/modules/binds.lua`, `niri/config/keybinds.kdl`); `scripts/setup.sh` wires the checkout and writes the compositor stubs, not the binds. Left click or rest on a bar glyph opens its panel.

| Keybind | Action |
|---------|--------|
| `Super + A` | Launcher |
| `Super + Tab` | Overview (Hyprland and niri) |
| `Super + 1..0` | Desk |
| `Super + Q` | kitty |
| `Super + E` | yazi (float 70%) |
| `Super + V` | Clipboard |
| `Super + C` | Close window |
| `Super + R` | Toggle float |
| `Super + B` | Pair buds |
| `Super + P` | Lock (Hyprland and niri) |
| `Super + L` | Lock (Hyprland only; niri uses `Mod+L` for focus right) |
| `Super + O` | Logout |
| `Super + Ctrl + ,` | Settings |
| `Super + Ctrl + A/W/C/B/N/S/D` | Audio, network, calendar, battery, notifications, System, DND |
| `Super + Space` | Keyboard layout |
| `Super + arrows` | Focus |
| `Super + H J K L` | Focus (niri) |
| `Super + Shift + arrows` | Resize (niri: columns/windows; Hyprland: pixels) |
| `Print` | Region screenshot |
| `Super + Print` | Window screenshot |
| `Alt + Print` | Active-output screenshot |

Summon without aiming at a glyph:

```bash
qs ipc call tanjun toggleLauncher
```

Full bind table (both compositors): [docs/keys.md](docs/keys.md).

## Install

```bash
git clone https://github.com/abeb021/Tanjun-shell.git
cd Tanjun-shell
bash scripts/setup.sh --hyprland   # or --niri
```

Needs Quickshell on `PATH`. `setup.sh` links the checkout to `~/.local/share/tanjun` and `shell/` to `~/.config/quickshell`, writes the Hyprland or niri compositor stub, seeds the default palette state, and installs lock PAM to `~/.config/tanjun/pam` via `shell/scripts/tanjun-pam.py` (mode 600). On Arch it installs missing packages (see [docs/install.md](docs/install.md)). Compositor binds and autostart live in `compositors/` and are not written by setup. Restart the compositor, or:

```bash
quickshell -p ~/.config/quickshell
```

> [!NOTE]
> PAM under `~/.config/tanjun/pam` is trusted like sudoers. Group- or world-writable files and directories are refused.

## Manual

1. [Install](docs/install.md) — clone, setup, packages, PAM
2. [Keys](docs/keys.md) — full binds, bar clicks, launcher prefixes
3. [Config](docs/config.md) — JSON pins, color, style, wallpaper
4. [IPC](docs/ipc.md) — all `qs ipc` verbs and properties
5. [Changelog](CHANGELOG.md) — release history and v3.6 audit hardening

Pins live in `~/.config/tanjun/config.json`. Copy [config.example.json](config.example.json) to start; omit a key and the default stays.

Widgets talk to `Compositor` only. Hyprland and niri each implement that contract.

```
shell/                  one Quickshell process
compositors/hyprland/   Lua rice
compositors/niri/       KDL rice
scripts/setup.sh        link checkout, write stubs, install PAM
tests/                  bash tests/run.sh (or python3 tests/run.py)
```

---

v3.6

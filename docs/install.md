# Install

```bash
git clone https://github.com/abeb021/Tanjun-shell.git
cd Tanjun-shell
bash scripts/setup.sh --hyprland   # or --niri
```

`setup.sh` links the checkout into `~/.local/share/tanjun` and `shell/` into `~/.config/quickshell`, writes the Hyprland (`~/.config/hypr/hyprland.lua` plus the default theme pointer) or niri (`~/.config/niri/config.kdl` plus the `~/.config/niri/tanjun` link) compositor stub, seeds `~/.local/state/tanjun/state.json` and niri's palette strip, and installs lock PAM to `~/.config/tanjun/pam` via `shell/scripts/tanjun-pam.py` (mode 600). That PAM directory is trusted like sudoers: group- or world-writable files or directories are refused. The shell also refreshes the PAM copy on start.

Compositor binds and autostart are not written by `setup.sh`; they live in `compositors/` (`hyprland/modules/binds.lua`, `hyprland/modules/autostart.lua`, `niri/config/keybinds.kdl`, `niri/config/autostart.kdl`) and are loaded from the checkout/stub.

Needs [Quickshell](https://quickshell.outfoxxed.me) on `PATH`. Compositor rice lives next to the shell, not inside it:

```
compositors/hyprland/   lua rice, one concern per modules/ file
compositors/niri/       kdl rice
shell/                  Quickshell (bar, launcher, lock, settings, …)
scripts/setup.sh        link checkout, write stubs, install PAM
```

Restart the compositor after setup, or start Quickshell yourself:

```bash
quickshell -p ~/.config/quickshell
```

## Packages

`setup.sh` checks and installs missing packages with `pacman` on Arch (falling back to `yay`/`paru` for AUR names). The core set includes:

- `quickshell`, `matugen` (wallpaper palettes), `python3` (`python` on Arch; scripts and PAM helper), `libnotify` (`notify-send` for Bluetooth/clipboard notices)
- `cliphist`, `wl-clipboard`, `brightnessctl`, `playerctl`, `libqalculate`, `kitty`, `yazi`, `bluez-utils`, `ffmpeg`, `mpvpaper`
- `ttf-jetbrains-mono`, `noto-fonts-cjk`, `ttf-nerd-fonts-symbols`
- Hyprland: `hyprland`, `hyprpaper`, `hyprsunset`, `hyprshot`
- niri: `niri`, `swaybg`, `xwayland-satellite`, `wl-gammarelay-rs` (night light)
- optional OBS recording (`scripts/record.sh`, `scripts/obs-rec.py`): `python-websocket-client` (install `obs-studio` separately)

## NixOS / Home Manager

The repo ships a flake with `homeManagerModules.default` and an optional `nixosModules.default`.

1. Add a flake input:

```nix
tanjun.url = "github:abeb021/Tanjun-shell";
tanjun.inputs.nixpkgs.follows = "nixpkgs";
```

2. Import the Home Manager module:

```nix
{ inputs, ... }:
{
  imports = [ inputs.tanjun.homeManagerModules.default ];
  programs.tanjun = {
    enable = true;
    compositor = "hyprland"; # or "niri"
  };
}
```

If you also import the NixOS module, give it the same compositor so it enables the right session and portals:

```nix
{
  imports = [ inputs.tanjun.nixosModules.default ];
  programs.tanjun = {
    enable = true;
    compositor = "hyprland"; # or "niri"
  };
}
```

`checkout` defaults to the pinned flake source (`nix flake update tanjun` to move versions). For live edits against a git clone:

```nix
programs.tanjun.checkout = "/path/to/Tanjun-shell";
```

On rebuild, Home Manager:

- symlinks `~/.local/share/tanjun` and `~/.config/quickshell` to that checkout
- writes the Hyprland or niri compositor stub under `~/.config`
- installs `tanjun-quickshell` (same binary as `quickshell -p ~/.config/quickshell`) plus the plain `quickshell`/`qs` binaries used by the compositor autostart and binds, `matugen` for wallpaper palettes, `python3`, `libnotify`, and `python-websocket-client` for optional OBS recording, plus `wl-gammarelay-rs` and `swaybg` on niri (niri draws no wallpaper itself)

The other runtime tools (`cliphist`, `wl-clipboard`, `brightnessctl`, `playerctl`, `libqalculate`, `ffmpeg`, compositor helpers) stay in your NixOS modules. Hyprland autostart in the Tanjun rice still starts Quickshell; you can call `tanjun-quickshell` manually instead.

**Do not set `QT_QUICK_BACKEND=software` in Hyprland `env =` or shell `export`.** Quickshell no longer forces it. On Hyprland + systemd/uwsm, session variables are copied into `systemd --user` and D-Bus activation (`dbus-update-activation-environment`, `systemctl --user import-environment`) so apps started from the Tanjun launcher inherit the same Qt env as the compositor. A global or compositor-wide `software` backend then breaks other Qt Quick apps (e.g. AmneziaVPN). Use `VAR=value command` only when you truly need a one-off override for that process.

Compositor integration on NixOS is the same as on Arch: rice lives in the checkout under `compositors/`, not inside the HM module.

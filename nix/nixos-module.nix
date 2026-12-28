# Optional system-side defaults when Tanjun is the session shell.
# User session links and compositor stubs live in the Home Manager module.
{
  config,
  lib,
  pkgs,
  options,
  ...
}:

let
  cfg = config.programs.tanjun;
in
{
  options.programs.tanjun = {
    enable = lib.mkEnableOption "system packages commonly used with Tanjun";

    compositor = lib.mkOption {
      type = lib.types.enum [
        "hyprland"
        "niri"
      ];
      default = "hyprland";
      description = "Compositor to enable system-side defaults for.";
    };
  };

  config = lib.mkIf cfg.enable (
    lib.mkMerge [
      {
        xdg.portal = {
          enable = lib.mkDefault true;
          extraPortals = lib.mkDefault (
            [ pkgs.xdg-desktop-portal-gtk ]
            ++ lib.optional (cfg.compositor == "hyprland") pkgs.xdg-desktop-portal-hyprland
          );
        };

        security.rtkit.enable = lib.mkDefault true;
        services.power-profiles-daemon.enable = lib.mkDefault true;
        services.upower.enable = lib.mkDefault true;

        # Night light on niri is driven through wlr-gamma-control by
        # wl-gammarelay-rs; Hyprland uses hyprsunset. matugen derives the
        # wallpaper palette for the shell; Hyprland shows it with hyprpaper
        # and niri with swaybg. xwayland-satellite runs XWayland under niri.
        environment.systemPackages =
          [
            pkgs.matugen
            # Shell scripts (paint, pam, wait) run on Python 3; include the
            # optional OBS helper's websocket-client module.
            (pkgs.python3.withPackages (ps: [ ps.websocket-client ]))
            # Compositor binds and scripts call notify-send.
            pkgs.libnotify
          ]
          ++ lib.optionals (cfg.compositor == "hyprland") [
            pkgs.hyprsunset
            pkgs.hyprpaper
          ]
          ++ lib.optionals (cfg.compositor == "niri") [
            pkgs.wl-gammarelay-rs
            pkgs.swaybg
            pkgs.xwayland-satellite
          ];
      }

      # `programs.niri` is not available on every nixpkgs revision.
      (lib.optionalAttrs (options.programs ? niri) {
        programs.niri.enable = lib.mkDefault (cfg.compositor == "niri");
      })

      {
        programs.hyprland.enable = lib.mkDefault (cfg.compositor == "hyprland");
      }
    ]
  );
}

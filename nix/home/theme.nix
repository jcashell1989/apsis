{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.apsis;
  palette = import ../../lib/palette.nix;
  apsisPkgs = import ../packages.nix { inherit pkgs lib; };
  apsisAssets = ../../assets;
  isLinux = pkgs.stdenv.hostPlatform.isLinux;
  isDarwin = pkgs.stdenv.hostPlatform.isDarwin;

  wallpaperSuffix =
    if cfg.wallpaperVariant == "default" then
      ""
    else
      "-${cfg.wallpaperVariant}";
  darkWallpaperPng = "${apsisAssets}/wallpapers/dark/apsis${wallpaperSuffix}-dark.png";
  lightWallpaperPng = "${apsisAssets}/wallpapers/light/apsis${wallpaperSuffix}-light.png";

  apsisDynamicHeic = apsisPkgs.mkDynamicHeic {
    variant = cfg.wallpaperVariant;
  };

  apsisPolarity = apsisPkgs.mkPolarityTool {
    latitude = cfg.location.latitude;
    longitude = cfg.location.longitude;
    syncT3Theme = cfg.t3Theme.enable;
    cursorTheme = cfg.cursor.name;
    cursorSize = cfg.cursor.size;
  };
in
{
  options.apsis = {
    wallpaperVariant = lib.mkOption {
      type = lib.types.enum [
        "default"
        "macbook"
      ];
      default = "default";
      description = "Wallpaper layout variant ('default' = 3840x2160 16:9, 'macbook' = 3024x1964 14-inch MacBook Pro XDR).";
    };

    location = {
      latitude = lib.mkOption {
        type = lib.types.nullOr lib.types.number;
        default = null;
        example = 34.0522;
        description = "Optional latitude in decimal degrees for offline NOAA solar auto-polarity and Open-Meteo weather.";
      };
      longitude = lib.mkOption {
        type = lib.types.nullOr lib.types.number;
        default = null;
        example = -118.2437;
        description = "Optional longitude in decimal degrees for offline NOAA solar auto-polarity and Open-Meteo weather.";
      };
    };

    t3Theme.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Sync the Apsis theme into ~/.t3/userdata/themes/apsis.json when T3 Code is installed.";
    };

    cursor = {
      name = lib.mkOption {
        type = lib.types.str;
        default = "Bibata-Modern-Classic";
        description = "GTK cursor theme name written by apsis-polarity on Linux.";
      };
      size = lib.mkOption {
        type = lib.types.int;
        default = 24;
        description = "GTK cursor size written by apsis-polarity on Linux.";
      };
    };
  };

  config = {
    # Cross-platform Apsis themes (Zed, Ghostty dark/light + CRT shader, btop dark/light).
    xdg.configFile = {
      "zed/themes/apsis.json".text = builtins.toJSON palette.zedTheme;
      "ghostty/themes/apsis-dark".text = palette.ghosttyThemes.dark;
      "ghostty/themes/apsis-light".text = palette.ghosttyThemes.light;
      "ghostty/shaders/apsis-crt.glsl".source = "${apsisAssets}/shaders/apsis-crt.glsl";
      "btop/themes/apsis-dark.theme".text = palette.btopThemes.dark;
      "btop/themes/apsis-light.theme".text = palette.btopThemes.light;
    };

    home.packages = [ apsisPolarity ];

    # Deploy Apsis wallpapers cross-platform, plus Quickshell SVG/engraving assets on Linux.
    home.file = lib.mkMerge [
      {
        "Pictures/Wallpapers/apsis/dark/apsis-dark.png" = {
          source = darkWallpaperPng;
          onChange = lib.optionalString isLinux ''
            ${pkgs.systemd}/bin/systemctl --user try-restart apsis-shell.service 2>/dev/null || true
          '';
        };
        "Pictures/Wallpapers/apsis/light/apsis-light.png" = {
          source = lightWallpaperPng;
          onChange = lib.optionalString isLinux ''
            ${pkgs.systemd}/bin/systemctl --user try-restart apsis-shell.service 2>/dev/null || true
          '';
        };
      }
      (lib.mkIf isDarwin {
        "Pictures/Wallpapers/apsis/apsis-dynamic.heic" = {
          source = apsisDynamicHeic;
          onChange = ''
            ${apsisPolarity}/bin/apsis-polarity wallpaper || true
          '';
        };
      })
      (lib.mkIf isLinux {
        ".local/share/apsis/tarot" = {
          source = "${apsisAssets}/tarot";
          recursive = true;
        };
        ".local/share/apsis/widgets" = {
          source = "${apsisAssets}/widgets";
          recursive = true;
        };
        ".local/share/apsis/engravings" = {
          source = "${apsisAssets}/engravings";
          recursive = true;
        };
      })
    ];

    # Seed initial Apsis polarity files before linkGeneration/onFilesChange so Ghostty
    # (on Linux) and btop/T3 Code (on both Linux and macOS) always see valid themes on activation.
    home.activation.syncApsisPolarity = lib.hm.dag.entryBetween [ "linkGeneration" ] [ "writeBoundary" ] ''
      run ${apsisPolarity}/bin/apsis-polarity sync || true
    '';
  };
}

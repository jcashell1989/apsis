{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.apsis.shell;
  loc = config.apsis.location;
  palette = (import ../../lib/palette.nix).quickshellPalette;

  shellConfig = {
    location = {
      latitude = loc.latitude;
      longitude = loc.longitude;
    };
    weather = {
      enabled = cfg.weather.enable;
      units = cfg.weather.units;
    };
    vpnLamp = {
      enabled = cfg.vpnLamp.enable;
      label = cfg.vpnLamp.label;
    };
    monitorCommand = cfg.monitorCommand;
    dockApps = cfg.dockApps;
    pinnedApps = cfg.pinnedApps;
  };
in
{
  imports = [
    ./theme.nix
  ];

  options.apsis.shell = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Enable the Apsis Quickshell desktop shell and systemd user service.";
    };

    weather = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = loc.latitude != null && loc.longitude != null;
        defaultText = lib.literalExpression "config.apsis.location.latitude != null && config.apsis.location.longitude != null";
        description = "Enable the keyless Open-Meteo weather widget and solar ephemeris feed (requires apsis.location).";
      };

      units = lib.mkOption {
        type = lib.types.enum [
          "metric"
          "imperial"
        ];
        default = "metric";
        description = "Unit system for weather temperature and wind speed ('metric' = °C / km/h, 'imperial' = °F / MPH).";
      };
    };

    vpnLamp = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "Show a Tailscale VPN status annunciator lamp in the top bar.";
      };

      label = lib.mkOption {
        type = lib.types.str;
        default = "VPN";
        description = "Short uppercase label for the VPN annunciator lamp (e.g. 'VPN' or 'LAB').";
      };
    };

    monitorCommand = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [
        "ghostty"
        "-e"
        "btop"
      ];
      description = "Command executed when clicking the CPU/MEM telemetry pill in the top bar.";
    };

    dockApps = lib.mkOption {
      type = lib.types.listOf (
        lib.types.submodule {
          options = {
            glyph = lib.mkOption {
              type = lib.types.str;
              description = "Short 1-2 character label or glyph displayed on the radial dock medallion.";
            };
            cmd = lib.mkOption {
              type = lib.types.listOf lib.types.str;
              description = "Command and arguments launched when clicking the medallion.";
            };
          };
        }
      );
      default = [
        {
          glyph = ">_";
          cmd = [ "ghostty" ];
        }
        {
          glyph = "✎";
          cmd = [ "zeditor" ];
        }
        {
          glyph = "◎";
          cmd = [ "firefox" ];
        }
        {
          glyph = "▣";
          cmd = [ "nautilus" ];
        }
      ];
      description = "Pinned app medallions on the right half of the bottom radial taskbar.";
    };

    pinnedApps = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [
        "ghostty"
        "zed"
        "firefox"
        "zen"
        "nautilus"
      ];
      description = "Case-insensitive substrings matched against desktop entry names/IDs for the Launcher PINNED tab.";
    };
  };

  config = lib.mkIf cfg.enable {
    xdg.configFile."quickshell/apsis" = {
      source = ../../shell/qml;
      recursive = true;
    };

    xdg.configFile."quickshell/apsis/palette.json".text = builtins.toJSON palette;
    xdg.configFile."quickshell/apsis/config.json".text = builtins.toJSON shellConfig;

    systemd.user.services.apsis-shell = {
      Unit = {
        Description = "Apsis Quickshell Desktop Shell";
        PartOf = [ "hyprland-session.target" ];
        After = [ "hyprland-session.target" ];
      };
      Service = {
        ExecStart = "${pkgs.quickshell}/bin/quickshell -p %h/.config/quickshell/apsis";
        Restart = "on-failure";
        RestartSec = 2;
        Environment = [
          "QS_NO_RELOAD_POPUP=1"
          "QT_QUICK_CONTROLS_STYLE=Basic"
          "QT_QPA_PLATFORMTHEME=gtk3"
          "XDG_CURRENT_DESKTOP=Hyprland"
        ];
      };
      Install = {
        WantedBy = [ "hyprland-session.target" ];
      };
    };
  };
}

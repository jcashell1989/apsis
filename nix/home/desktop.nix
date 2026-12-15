{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.apsis.desktop;

  screenshotRegion = pkgs.writeShellApplication {
    name = "screenshot-region";
    runtimeInputs = with pkgs; [
      coreutils
      grim
      satty
      slurp
      wl-clipboard
    ];
    text = ''
      mkdir -p "$HOME/Pictures/Screenshots"
      geom="$(slurp)" || exit 0
      grim -g "$geom" - | satty -f - \
        --output-filename "$HOME/Pictures/Screenshots/screenshot-$(date +%Y%m%d-%H%M%S).png" \
        --copy-command wl-copy
    '';
  };

  screenshotFull = pkgs.writeShellApplication {
    name = "screenshot-full";
    runtimeInputs = with pkgs; [
      coreutils
      grim
      satty
      wl-clipboard
    ];
    text = ''
      mkdir -p "$HOME/Pictures/Screenshots"
      grim - | satty -f - \
        --output-filename "$HOME/Pictures/Screenshots/screenshot-$(date +%Y%m%d-%H%M%S).png" \
        --copy-command wl-copy
    '';
  };

  apsisOsd = pkgs.writeShellApplication {
    name = "apsis-osd";
    runtimeInputs = with pkgs; [
      brightnessctl
      coreutils
      gawk
      gnugrep
      playerctl
      quickshell
      wireplumber
    ];
    text = ''
      set -euo pipefail
      cmd="''${1:-}"
      send_osd() {
        quickshell ipc -p "$HOME/.config/quickshell/apsis" call apsis showOsd "$1" "$2" >/dev/null 2>&1 || true
      }
      vol_pct() {
        wpctl get-volume @DEFAULT_AUDIO_SINK@ | awk '{ printf "%d", ($2 * 100 + 0.5) }'
      }
      case "$cmd" in
        vol-up)
          wpctl set-mute @DEFAULT_AUDIO_SINK@ 0
          wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+
          send_osd "VOL" "$(vol_pct)"
          ;;
        vol-down)
          wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-
          send_osd "VOL" "$(vol_pct)"
          ;;
        vol-mute)
          wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle
          if wpctl get-volume @DEFAULT_AUDIO_SINK@ | grep -q MUTED; then
            send_osd "MUTE" "0"
          else
            send_osd "VOL" "$(vol_pct)"
          fi
          ;;
        brt-up)
          brightnessctl -q set +5%
          pct="$(brightnessctl -m | awk -F, '{ gsub(/%/,"",$4); print $4 }')"
          send_osd "BRT" "$pct"
          ;;
        brt-down)
          brightnessctl -q set 5%-
          pct="$(brightnessctl -m | awk -F, '{ gsub(/%/,"",$4); print $4 }')"
          send_osd "BRT" "$pct"
          ;;
        media-toggle) playerctl play-pause || true ;;
        media-next)   playerctl next || true ;;
        media-prev)   playerctl previous || true ;;
        *)
          printf 'Usage: apsis-osd <vol-up|vol-down|vol-mute|brt-up|brt-down|media-toggle|media-next|media-prev>\n' >&2
          exit 2
          ;;
      esac
    '';
  };
in
{
  imports = [
    ./theme.nix
    ./shell.nix
  ];

  options.apsis.desktop = {
    terminal = lib.mkOption {
      type = lib.types.str;
      default = "ghostty";
      description = "Terminal command bound to Super+Return in Hyprland.";
    };

    fileManager = lib.mkOption {
      type = lib.types.str;
      default = "nautilus";
      description = "File manager command bound to Super+E in Hyprland.";
    };

    kbLayout = lib.mkOption {
      type = lib.types.str;
      default = "us";
      description = "XKB keyboard layout configured in Hyprland.";
    };

    hyprland = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Configure Hyprland (0.57+ Lua config) with Apsis master layout, live borders, and keybinds.";
      };

      extraConfig = lib.mkOption {
        type = lib.types.lines;
        default = "";
        description = "Additional Hyprland Lua configuration appended after Apsis defaults.";
      };
    };

    hypridle = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Configure hypridle to lock with Apsis LockScreen and turn off displays on idle.";
      };

      lockTimeout = lib.mkOption {
        type = lib.types.int;
        default = 300;
        description = "Idle timeout in seconds before locking the session.";
      };

      dpmsTimeout = lib.mkOption {
        type = lib.types.int;
        default = 330;
        description = "Idle timeout in seconds before turning off displays via DPMS.";
      };
    };
  };

  config = {
    home.packages = [
      screenshotRegion
      screenshotFull
      apsisOsd
      pkgs.adwaita-icon-theme
      pkgs.gnome-themes-extra
      pkgs.papirus-icon-theme
    ];

    # Consistent cursor theme across Hyprland hosts while `apsis-polarity` owns mutable
    # GTK3/GTK4 settings.ini, gtk.css, and Papirus Dark/Light icon polarity live without rebuilds.
    home.pointerCursor = {
      enable = lib.mkDefault true;
      name = lib.mkDefault config.apsis.cursor.name;
      package = lib.mkDefault pkgs.bibata-cursors;
      size = lib.mkDefault config.apsis.cursor.size;
      gtk.enable = lib.mkDefault false;
      x11.enable = lib.mkDefault true;
    };

    home.sessionVariables = {
      QT_QPA_PLATFORMTHEME = lib.mkDefault "gtk3";
    };

    # Hyprland 0.57+ native Lua configuration in `master` layout with Apsis geometry,
    # live OKLCH borders (~/.config/hypr/apsis-colors.lua), and layer-shell blur
    # for Apsis Quickshell popups.
    wayland.windowManager.hyprland = lib.mkIf cfg.hyprland.enable {
      enable = true;
      systemd.enable = true;

      extraConfig = ''
        -- Default monitor fallback (override per-host as needed)
        hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

        -- General, Master-stack layout, Decoration, Animations, Input, Misc
        hl.config({
          general = {
            layout = "master",
            gaps_in = 6,
            gaps_out = 10,
            border_size = 1,
            resize_on_border = true,
          },
          master = {
            mfact = 0.55,
            new_status = "slave",
            new_on_top = false,
          },
          decoration = {
            rounding = 2,
            active_opacity = 1.0,
            inactive_opacity = 1.0,
            shadow = {
              enabled = true,
              range = 18,
              render_power = 3,
              color = "rgba(16, 22, 16, 0.53)",
            },
            blur = {
              enabled = true,
              size = 5,
              passes = 2,
              new_optimizations = true,
            },
          },
          animations = {
            enabled = true,
          },
          misc = {
            disable_hyprland_logo = true,
            disable_splash_rendering = true,
            force_default_wallpaper = 0,
          },
          input = {
            kb_layout = "${cfg.kbLayout}",
            follow_mouse = 1,
            touchpad = {
              natural_scroll = true,
            },
          },
        })

        hl.curve("apsisOut", { type = "bezier", points = { { 0.22, 1.0 }, { 0.36, 1.0 } } })
        hl.animation({ leaf = "windows",    enabled = true, speed = 4, bezier = "apsisOut" })
        hl.animation({ leaf = "windowsOut", enabled = true, speed = 3, bezier = "apsisOut", style = "popin 92%" })
        hl.animation({ leaf = "fade",       enabled = true, speed = 4, bezier = "apsisOut" })
        hl.animation({ leaf = "workspaces", enabled = true, speed = 4, bezier = "apsisOut", style = "slide" })

        -- Layer-shell blur for Apsis Quickshell popups (Control Panel, Polarity Folio, Tarot Tray, OSD)
        hl.layer_rule({ match = { namespace = "apsis:panel" }, blur = true, ignore_alpha = 0.2 })

        -- Load live OKLCH Dark/Light border colors managed by `apsis-polarity`
        pcall(dofile, os.getenv("HOME") .. "/.config/hypr/apsis-colors.lua")

        -- Autostart clipboard history watchers for Launcher /CLIP tab and sync Hyprland-scoped GTK/portal settings
        hl.on("hyprland.start", function()
          hl.exec_cmd("wl-paste --type text --watch cliphist store")
          hl.exec_cmd("wl-paste --type image --watch cliphist store")
          hl.exec_cmd("apsis-polarity sync")
        end)

        local mod = "SUPER"
        local qsIpc = "quickshell ipc -p " .. os.getenv("HOME") .. "/.config/quickshell/apsis call apsis "

        -- Super-key tap opens Orbital Almanac Launcher
        hl.bind(mod .. " + Super_L", hl.dsp.exec_cmd(qsIpc .. "toggleLauncher"), { release = true })

        -- Core apps & overlays
        hl.bind(mod .. " + Return",    hl.dsp.exec_cmd("${cfg.terminal}"))
        hl.bind(mod .. " + E",         hl.dsp.exec_cmd("${cfg.fileManager}"))
        hl.bind(mod .. " + SHIFT + S", hl.dsp.exec_cmd("screenshot-region"))
        hl.bind("Print",               hl.dsp.exec_cmd("screenshot-full"))
        hl.bind(mod .. " + Q",         hl.dsp.window.close())
        hl.bind(mod .. " + Escape",    hl.dsp.exec_cmd(qsIpc .. "lock"))
        hl.bind(mod .. " + SHIFT + E", hl.dsp.exec_cmd(qsIpc .. "togglePower"))
        hl.bind(mod .. " + SHIFT + P", hl.dsp.exec_cmd("apsis-polarity toggle"))

        -- Master-stack layout controls
        hl.bind(mod .. " + SHIFT + Return", hl.dsp.layout("swapwithmaster"))
        hl.bind(mod .. " + I",              hl.dsp.layout("addmaster"))
        hl.bind(mod .. " + D",              hl.dsp.layout("removemaster"))
        hl.bind(mod .. " + Minus",          hl.dsp.layout("mfact -0.04"))
        hl.bind(mod .. " + Equal",          hl.dsp.layout("mfact +0.04"))

        -- Focus & movement (HJKL + arrows)
        hl.bind(mod .. " + H",     hl.dsp.focus({ direction = "l" }))
        hl.bind(mod .. " + J",     hl.dsp.focus({ direction = "d" }))
        hl.bind(mod .. " + K",     hl.dsp.focus({ direction = "u" }))
        hl.bind(mod .. " + L",     hl.dsp.focus({ direction = "r" }))
        hl.bind(mod .. " + Left",  hl.dsp.focus({ direction = "l" }))
        hl.bind(mod .. " + Down",  hl.dsp.focus({ direction = "d" }))
        hl.bind(mod .. " + Up",    hl.dsp.focus({ direction = "u" }))
        hl.bind(mod .. " + Right", hl.dsp.focus({ direction = "r" }))

        hl.bind(mod .. " + SHIFT + H",     hl.dsp.window.swap({ direction = "l" }))
        hl.bind(mod .. " + SHIFT + J",     hl.dsp.window.swap({ direction = "d" }))
        hl.bind(mod .. " + SHIFT + K",     hl.dsp.window.swap({ direction = "u" }))
        hl.bind(mod .. " + SHIFT + L",     hl.dsp.window.swap({ direction = "r" }))
        hl.bind(mod .. " + SHIFT + Left",  hl.dsp.window.swap({ direction = "l" }))
        hl.bind(mod .. " + SHIFT + Down",  hl.dsp.window.swap({ direction = "d" }))
        hl.bind(mod .. " + SHIFT + Up",    hl.dsp.window.swap({ direction = "u" }))
        hl.bind(mod .. " + SHIFT + Right", hl.dsp.window.swap({ direction = "r" }))

        -- Window states & scratchpad
        hl.bind(mod .. " + T",             hl.dsp.window.float({ action = "toggle" }))
        hl.bind(mod .. " + P",             hl.dsp.window.pin())
        hl.bind(mod .. " + F",             hl.dsp.window.fullscreen())
        hl.bind(mod .. " + M",             hl.dsp.window.fullscreen({ mode = 1 }))
        hl.bind(mod .. " + Space",         hl.dsp.workspace.toggle_special("magic"))
        hl.bind(mod .. " + SHIFT + Space", hl.dsp.window.move({ workspace = "special:magic" }))

        -- Workspaces 1..9
        for i = 1, 9 do
          hl.bind(mod .. " + " .. i,           hl.dsp.focus({ workspace = i }))
          hl.bind(mod .. " + SHIFT + " .. i,   hl.dsp.window.move({ workspace = i }))
        end

        -- Mouse move/resize
        hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
        hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

        -- Media, volume, and brightness keys (active even when locked)
        hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("apsis-osd vol-up"),       { locked = true, repeating = true })
        hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("apsis-osd vol-down"),     { locked = true, repeating = true })
        hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("apsis-osd brt-up"),       { locked = true, repeating = true })
        hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("apsis-osd brt-down"),     { locked = true, repeating = true })
        hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("apsis-osd vol-mute"),     { locked = true })
        hl.bind("XF86AudioPlay",         hl.dsp.exec_cmd("apsis-osd media-toggle"), { locked = true })
        hl.bind("XF86AudioNext",         hl.dsp.exec_cmd("apsis-osd media-next"),   { locked = true })
        hl.bind("XF86AudioPrev",         hl.dsp.exec_cmd("apsis-osd media-prev"),   { locked = true })
      ''
      + lib.optionalString (cfg.hyprland.extraConfig != "") ("\n" + cfg.hyprland.extraConfig);
    };

    # Idle management (override services.hypridle.settings.listener on desktops if desired)
    services.hypridle = lib.mkIf cfg.hypridle.enable {
      enable = true;
      settings = {
        general = {
          lock_cmd = "quickshell ipc -p $HOME/.config/quickshell/apsis call apsis lock";
          before_sleep_cmd = "quickshell ipc -p $HOME/.config/quickshell/apsis call apsis lock";
          after_sleep_cmd = "hyprctl dispatch 'hl.dsp.dpms(\"on\")'";
        };
        listener = lib.mkDefault [
          {
            timeout = cfg.hypridle.lockTimeout;
            on-timeout = "quickshell ipc -p $HOME/.config/quickshell/apsis call apsis lock";
          }
          {
            timeout = cfg.hypridle.dpmsTimeout;
            on-timeout = "hyprctl dispatch 'hl.dsp.dpms(\"off\")'";
            on-resume = "hyprctl dispatch 'hl.dsp.dpms(\"on\")'";
          }
        ];
      };
    };
  };
}

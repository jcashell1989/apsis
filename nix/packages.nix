{
  pkgs,
  lib ? pkgs.lib,
}:
let
  palette = import ../lib/palette.nix;
  apsisAssets = ../assets;
  isLinux = pkgs.stdenv.hostPlatform.isLinux;

  polarityTemplates = pkgs.runCommand "apsis-polarity-templates" { } ''
    mkdir -p "$out/dark" "$out/light"
    cat > "$out/dark/ghostty" <<'EOF'
${palette.ghosttyThemes.dark}
EOF
    cat > "$out/light/ghostty" <<'EOF'
${palette.ghosttyThemes.light}
EOF
    cat > "$out/dark/btop.theme" <<'EOF'
${palette.btopThemes.dark}
EOF
    cat > "$out/light/btop.theme" <<'EOF'
${palette.btopThemes.light}
EOF
    cat > "$out/dark/gtk3.css" <<'EOF'
${palette.gtk3Css.dark}
EOF
    cat > "$out/light/gtk3.css" <<'EOF'
${palette.gtk3Css.light}
EOF
    cat > "$out/dark/gtk4.css" <<'EOF'
${palette.gtkCss.dark}
EOF
    cat > "$out/light/gtk4.css" <<'EOF'
${palette.gtkCss.light}
EOF
    cat > "$out/dark/hypr-colors.lua" <<'EOF'
${palette.hyprColors.dark}
EOF
    cat > "$out/light/hypr-colors.lua" <<'EOF'
${palette.hyprColors.light}
EOF
    cat > "$out/t3-apsis.json" <<'EOF'
${builtins.toJSON palette.t3Theme}
EOF
  '';

  themes = pkgs.runCommand "apsis-themes" { } ''
    mkdir -p "$out"/{ghostty/shaders,zed,btop,t3,zen,gtk3,gtk4,hypr,quickshell}

    cat > "$out/ghostty/apsis-dark" <<'EOF'
${palette.ghosttyThemes.dark}
EOF
    cat > "$out/ghostty/apsis-light" <<'EOF'
${palette.ghosttyThemes.light}
EOF
    cp "${apsisAssets}/shaders/apsis-crt.glsl" "$out/ghostty/shaders/apsis-crt.glsl"

    cat > "$out/zed/apsis.json" <<'EOF'
${builtins.toJSON palette.zedTheme}
EOF
    cat > "$out/btop/apsis-dark.theme" <<'EOF'
${palette.btopThemes.dark}
EOF
    cat > "$out/btop/apsis-light.theme" <<'EOF'
${palette.btopThemes.light}
EOF
    cat > "$out/t3/apsis.json" <<'EOF'
${builtins.toJSON palette.t3Theme}
EOF
    cat > "$out/zen/userChrome.css" <<'EOF'
${palette.zenUserChrome}
EOF
    cat > "$out/gtk3/apsis-dark.css" <<'EOF'
${palette.gtk3Css.dark}
EOF
    cat > "$out/gtk3/apsis-light.css" <<'EOF'
${palette.gtk3Css.light}
EOF
    cat > "$out/gtk4/apsis-dark.css" <<'EOF'
${palette.gtkCss.dark}
EOF
    cat > "$out/gtk4/apsis-light.css" <<'EOF'
${palette.gtkCss.light}
EOF
    cat > "$out/hypr/apsis-dark.lua" <<'EOF'
${palette.hyprColors.dark}
EOF
    cat > "$out/hypr/apsis-light.lua" <<'EOF'
${palette.hyprColors.light}
EOF
    cat > "$out/quickshell/palette.json" <<'EOF'
${builtins.toJSON palette.quickshellPalette}
EOF
  '';

  wallpapers = pkgs.runCommand "apsis-wallpapers" { } ''
    mkdir -p "$out"/{dark,light,svg}
    cp "${apsisAssets}/wallpapers/dark/"*.png "$out/dark/"
    cp "${apsisAssets}/wallpapers/light/"*.png "$out/light/"
    cp "${apsisAssets}/wallpapers/"*.svg "$out/svg/"
  '';

  mkDynamicHeic =
    {
      variant ? "default",
    }:
    let
      suffix = if variant == "default" then "" else "-${variant}";
      darkPng = "${apsisAssets}/wallpapers/dark/apsis${suffix}-dark.png";
      lightPng = "${apsisAssets}/wallpapers/light/apsis${suffix}-light.png";
    in
    pkgs.runCommand "apsis${suffix}-dynamic.heic"
      {
        nativeBuildInputs = with pkgs; [
          libheif
          exiftool
          python3
        ];
      }
      ''
        heif-enc --quality 95 -o "$out" \
          "${lightPng}" \
          "${darkPng}"

        python3 - <<'PY' > apr.xmp
import base64, plistlib
b64 = base64.b64encode(plistlib.dumps({"l": 0, "d": 1}, fmt=plistlib.FMT_BINARY)).decode()
print(f"""<?xpacket begin="" id="W5M0MpCehiHzreSzNTczkc9d"?>
<x:xmpmeta xmlns:x="adobe:ns:meta/">
 <rdf:RDF xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#">
  <rdf:Description rdf:about="" xmlns:apple_desktop="http://ns.apple.com/namespace/1.0/">
   <apple_desktop:apr>{b64}</apple_desktop:apr>
  </rdf:Description>
 </rdf:RDF>
</x:xmpmeta>
<?xpacket end="w"?>""")
PY

        exiftool -overwrite_original '-xmp<=apr.xmp' "$out"
      '';

  syncT3ThemeFn =
    enabled:
    if !enabled then
      ''
        sync_t3_theme() {
          return 0
        }
      ''
    else
      ''
        sync_t3_theme() {
          local userdata="$HOME/.t3/userdata"
          if [[ ! -d "$userdata" ]]; then
            if ! command -v t3 >/dev/null 2>&1 \
              && ! command -v t3code-desktop >/dev/null 2>&1 \
              && [[ ! -x /opt/homebrew/bin/t3 ]] \
              && [[ ! -d "/Applications/T3 Code.app" ]] \
              && [[ ! -d "/Applications/T3 Code (Beta).app" ]] \
              && [[ ! -d "/Applications/T3 Code (Alpha).app" ]]; then
              return 0
            fi
            mkdir -p "$userdata"
            chmod 0700 "$userdata"
          fi

          python3 - "$templates/t3-apsis.json" "$userdata" <<'PY'
import datetime, json, os, pathlib, sys, tempfile

src = pathlib.Path(sys.argv[1])
userdata = pathlib.Path(sys.argv[2])
themes_dir = userdata / "themes"
themes_dir.mkdir(parents=True, exist_ok=True)
theme_dst = themes_dir / "apsis.json"

desired_theme_bytes = src.read_bytes()
needs_theme_write = (
    theme_dst.is_symlink()
    or not theme_dst.is_file()
    or theme_dst.read_bytes() != desired_theme_bytes
)
if needs_theme_write:
    fd, tmp_name = tempfile.mkstemp(prefix=".apsis.", suffix=".tmp", dir=str(themes_dir))
    try:
        with os.fdopen(fd, "wb") as f:
            f.write(desired_theme_bytes)
        os.chmod(tmp_name, 0o644)
        os.replace(tmp_name, theme_dst)
    except Exception:
        try:
            os.unlink(tmp_name)
        except OSError:
            pass
        raise

settings_path = userdata / "settings.json"
data = {}
if settings_path.exists():
    raw = settings_path.read_text(encoding="utf-8")
    if raw.strip():
        try:
            parsed = json.loads(raw)
        except json.JSONDecodeError as exc:
            print(f"apsis-polarity: skipping invalid {settings_path}: {exc}", file=sys.stderr)
            sys.exit(0)
        if not isinstance(parsed, dict):
            print(f"apsis-polarity: skipping non-object {settings_path}", file=sys.stderr)
            sys.exit(0)
        data = parsed

cur_theme = data.get("defaultTheme")
cur_theme_at = data.get("defaultThemeSetAt")
cur_app = data.get("defaultAppearance")
cur_app_at = data.get("defaultAppearanceSetAt")

needs_settings_write = (
    cur_theme != "apsis"
    or not isinstance(cur_theme_at, str)
    or not cur_theme_at
    or cur_app != "system"
    or not isinstance(cur_app_at, str)
    or not cur_app_at
    or cur_app_at < cur_theme_at
)
if needs_settings_write:
    now = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%S.%f")[:-3] + "Z"
    data["defaultTheme"] = "apsis"
    data["defaultThemeSetAt"] = now
    data["defaultAppearance"] = "system"
    data["defaultAppearanceSetAt"] = now
    payload = (json.dumps(data, indent=2) + "\n").encode("utf-8")
    fd, tmp_name = tempfile.mkstemp(prefix=".settings.", suffix=".tmp", dir=str(userdata))
    try:
        with os.fdopen(fd, "wb") as f:
            f.write(payload)
        os.chmod(tmp_name, 0o600)
        os.replace(tmp_name, settings_path)
    except Exception:
        try:
            os.unlink(tmp_name)
        except OSError:
            pass
        raise
PY
        }
      '';

  mkPolarityTool =
    {
      latitude ? null,
      longitude ? null,
      syncT3Theme ? true,
      cursorTheme ? "Bibata-Modern-Classic",
      cursorSize ? 24,
    }:
    let
      hasCoords = latitude != null && longitude != null;
      solarPython =
        if hasCoords then
          ''
            import datetime, math
            now = datetime.datetime.now().astimezone()
            lat = math.radians(${toString latitude})
            lon = ${toString longitude}
            doy = now.timetuple().tm_yday
            tz_hrs = (now.utcoffset().total_seconds() if now.utcoffset() else 0) / 3600.0
            gamma = 2.0 * math.pi / 365.0 * (doy - 1 + (now.hour - 12) / 24.0)
            eqtime = 229.18 * (0.000075 + 0.001868*math.cos(gamma) - 0.032077*math.sin(gamma)
                               - 0.014615*math.cos(2*gamma) - 0.040849*math.sin(2*gamma))
            decl = (0.006918 - 0.399912*math.cos(gamma) + 0.070257*math.sin(gamma)
                    - 0.006758*math.cos(2*gamma) + 0.000907*math.sin(2*gamma)
                    - 0.002697*math.cos(3*gamma) + 0.00148*math.sin(3*gamma))
            cos_ha = (math.cos(math.radians(90.833)) / (math.cos(lat) * math.cos(decl))) - math.tan(lat) * math.tan(decl)
            cos_ha = max(-1.0, min(1.0, cos_ha))
            ha_deg = math.degrees(math.acos(cos_ha))
            sunrise_min = 720.0 - 4.0 * (lon + ha_deg) - eqtime + tz_hrs * 60.0
            sunset_min  = 720.0 - 4.0 * (lon - ha_deg) - eqtime + tz_hrs * 60.0
            now_min = now.hour * 60.0 + now.minute + now.second / 60.0
            print("light" if sunrise_min <= now_min < sunset_min else "dark")
          ''
        else
          ''
            import datetime
            now = datetime.datetime.now().astimezone()
            print("light" if 7 <= now.hour < 19 else "dark")
          '';
    in
    if isLinux then
      pkgs.writeShellApplication {
        name = "apsis-polarity";
        runtimeInputs = with pkgs; [
          coreutils
          dconf
          glib
          procps
          python3
        ];
        text = ''
          set -euo pipefail
          state_dir="''${XDG_STATE_HOME:-$HOME/.local/state}/apsis"
          state_file="$state_dir/polarity"
          mode_file="$state_dir/polarity-mode"
          templates="${polarityTemplates}"

          ${syncT3ThemeFn syncT3Theme}

          current="dark"
          if [[ -f "$state_file" ]]; then
            raw="$(tr -d '[:space:]' < "$state_file")"
            if [[ "$raw" == "light" || "$raw" == "dark" ]]; then
              current="$raw"
            fi
          fi

          mode="auto"
          if [[ -f "$mode_file" ]]; then
            rawm="$(tr -d '[:space:]' < "$mode_file")"
            if [[ "$rawm" == "auto" || "$rawm" == "manual" ]]; then
              mode="$rawm"
            fi
          fi

          solar_polarity() {
            python3 - <<'PY'
${solarPython}
PY
          }

          cmd="''${1:-status}"
          new_mode="$mode"
          case "$cmd" in
            status)
              printf '%s\n' "$current"
              exit 0
              ;;
            mode)
              printf '%s\n' "$mode"
              exit 0
              ;;
            auto)
              new_mode="auto"
              target="$(solar_polarity)"
              ;;
            sync)
              if [[ "$mode" == "auto" ]]; then
                target="$(solar_polarity)"
              else
                target="$current"
              fi
              ;;
            toggle)
              new_mode="manual"
              if [[ "$current" == "dark" ]]; then
                target="light"
              else
                target="dark"
              fi
              ;;
            dark|light)
              if [[ "''${2:-}" != "--keep-mode" ]]; then
                new_mode="manual"
              fi
              target="$cmd"
              ;;
            *)
              printf 'Usage: apsis-polarity <dark|light|auto|sync|toggle|status|mode>\n' >&2
              exit 2
              ;;
          esac

          mkdir -p "$state_dir" \
            "$HOME/.config/gtk-3.0" \
            "$HOME/.config/gtk-4.0" \
            "$HOME/.config/ghostty/themes" \
            "$HOME/.config/btop/themes" \
            "$HOME/.config/hypr"

          install -m 0644 "$templates/$target/gtk3.css" "$HOME/.config/gtk-3.0/gtk.css"
          install -m 0644 "$templates/$target/gtk4.css" "$HOME/.config/gtk-4.0/gtk.css"
          install -m 0644 "$templates/$target/ghostty" "$HOME/.config/ghostty/themes/apsis"
          install -m 0644 "$templates/$target/btop.theme" "$HOME/.config/btop/themes/apsis.theme"
          install -m 0644 "$templates/$target/hypr-colors.lua" "$HOME/.config/hypr/apsis-colors.lua"
          sync_t3_theme

          prefer_dark="1"
          icon_theme="Papirus-Dark"
          gtk_theme="Adwaita-dark"
          if [[ "$target" == "light" ]]; then
            prefer_dark="0"
            icon_theme="Papirus-Light"
            gtk_theme="Adwaita"
          fi

          is_hyprland=0
          if [[ -n "''${HYPRLAND_INSTANCE_SIGNATURE:-}" || "''${XDG_CURRENT_DESKTOP:-}" == *Hyprland* ]]; then
            is_hyprland=1
          fi

          for dir in "$HOME/.config/gtk-3.0" "$HOME/.config/gtk-4.0"; do
            ini="$dir/settings.ini"
            decoration_layout=""
            if [[ "$is_hyprland" == "1" ]]; then
              decoration_layout=":maximize,close"
            elif [[ -f "$ini" ]]; then
              while IFS= read -r line; do
                if [[ "$line" == gtk-decoration-layout=* ]]; then
                  decoration_layout="''${line#gtk-decoration-layout=}"
                  break
                fi
              done < "$ini"
            fi
            if [[ -L "$ini" ]]; then
              rm -f "$ini"
            fi
            {
              cat <<INI
[Settings]
gtk-application-prefer-dark-theme=$prefer_dark
gtk-theme-name=$gtk_theme
gtk-icon-theme-name=$icon_theme
gtk-cursor-theme-name=${cursorTheme}
gtk-cursor-theme-size=${toString cursorSize}
INI
              if [[ -n "$decoration_layout" ]]; then
                printf 'gtk-decoration-layout=%s\n' "$decoration_layout"
              fi
            } > "$ini"
          done

          tmp="$(mktemp "$state_dir/.mode.XXXXXX")"
          printf '%s\n' "$new_mode" > "$tmp"
          mv "$tmp" "$mode_file"

          tmp="$(mktemp "$state_dir/.polarity.XXXXXX")"
          printf '%s\n' "$target" > "$tmp"
          mv "$tmp" "$state_file"

          if command -v dconf >/dev/null 2>&1; then
            if [[ "$target" == "light" ]]; then
              dconf write /org/gnome/desktop/interface/color-scheme "'prefer-light'" 2>/dev/null || true
              dconf write /org/gnome/desktop/interface/gtk-theme "'Adwaita'" 2>/dev/null || true
              dconf write /org/gnome/desktop/interface/icon-theme "'Papirus-Light'" 2>/dev/null || true
            else
              dconf write /org/gnome/desktop/interface/color-scheme "'prefer-dark'" 2>/dev/null || true
              dconf write /org/gnome/desktop/interface/gtk-theme "'Adwaita-dark'" 2>/dev/null || true
              dconf write /org/gnome/desktop/interface/icon-theme "'Papirus-Dark'" 2>/dev/null || true
            fi
            if [[ "$is_hyprland" == "1" ]]; then
              dconf write /org/gnome/desktop/wm/preferences/button-layout "':maximize,close'" 2>/dev/null || true
            fi
          fi

          if [[ -n "''${HYPRLAND_INSTANCE_SIGNATURE:-}" ]] && command -v hyprctl >/dev/null 2>&1; then
            hyprctl reload >/dev/null 2>&1 || true
          fi
          pkill -USR2 -x ghostty 2>/dev/null || true
        '';
      }
    else
      pkgs.writeShellApplication {
        name = "apsis-polarity";
        runtimeInputs = with pkgs; [
          coreutils
          python3
        ];
        text = ''
          set -euo pipefail
          templates="${polarityTemplates}"

          ${syncT3ThemeFn syncT3Theme}

          detect_polarity() {
            local style=""
            if [[ -x /usr/bin/defaults ]]; then
              style="$(/usr/bin/defaults read -g AppleInterfaceStyle 2>/dev/null || true)"
            fi
            if [[ "$style" == "Dark" ]]; then
              printf 'dark\n'
            else
              printf 'light\n'
            fi
          }

          sync_files() {
            local target="$1"
            mkdir -p "$HOME/.config/btop/themes"
            install -m 0644 "$templates/$target/btop.theme" "$HOME/.config/btop/themes/apsis.theme"
            sync_t3_theme
          }

          set_wallpaper() {
            local target="$1"
            local wp="$HOME/Pictures/Wallpapers/apsis/apsis-dynamic.heic"
            if [[ ! -f "$wp" ]]; then
              wp="$HOME/Pictures/Wallpapers/apsis/$target/apsis-$target.png"
            fi
            if [[ -f "$wp" && -x /usr/bin/osascript ]]; then
              local resolved
              resolved="$(python3 -c 'import os, sys; print(os.path.realpath(sys.argv[1]))' "$wp" 2>/dev/null || printf '%s' "$wp")"
              local uid
              uid="$(/usr/bin/id -u)"
              local osa=(
                /usr/bin/osascript
                -e 'on run argv'
                -e 'tell application "System Events" to tell every desktop to set picture to (item 1 of argv)'
                -e 'end run'
                -- "$resolved"
              )
              if [[ -x /bin/launchctl ]]; then
                /bin/launchctl asuser "$uid" "''${osa[@]}" >/dev/null 2>&1 || "''${osa[@]}" >/dev/null 2>&1 || true
              else
                "''${osa[@]}" >/dev/null 2>&1 || true
              fi
            fi
          }

          set_appearance() {
            local target="$1"
            local dark_bool="false"
            if [[ "$target" == "dark" ]]; then
              dark_bool="true"
            fi
            if [[ -x /usr/bin/osascript ]]; then
              /usr/bin/osascript \
                -e "tell application \"System Events\" to tell appearance preferences to set dark mode to $dark_bool" \
                >/dev/null 2>&1 || true
            fi
          }

          cmd="''${1:-status}"
          case "$cmd" in
            status)
              detect_polarity
              ;;
            sync)
              sync_files "$(detect_polarity)"
              ;;
            wallpaper)
              set_wallpaper "$(detect_polarity)"
              ;;
            dark|light)
              set_appearance "$cmd"
              sync_files "$cmd"
              set_wallpaper "$cmd"
              ;;
            toggle)
              current="$(detect_polarity)"
              if [[ "$current" == "dark" ]]; then
                target="light"
              else
                target="dark"
              fi
              set_appearance "$target"
              sync_files "$target"
              set_wallpaper "$target"
              ;;
            *)
              printf 'Usage: apsis-polarity <dark|light|toggle|sync|wallpaper|status>\n' >&2
              exit 2
              ;;
          esac
        '';
      };

  apsis-polarity = mkPolarityTool { };

  bundle = pkgs.runCommand "apsis-bundle" { } ''
    mkdir -p "$out"
    ln -s "${themes}" "$out/themes"
    ln -s "${wallpapers}" "$out/wallpapers"
  '';
in
{
  inherit
    apsis-polarity
    bundle
    mkDynamicHeic
    mkPolarityTool
    polarityTemplates
    themes
    wallpapers
    ;
}

# Single source of truth for the Apsis OKLCH color-theory palette.
#
# Anchored on three locked pigments:
#   - Georgian Paint : #26352A  OKLCH(L 0.31, C 0.028, H 153°)
#   - Patina Brass   : #A68B58  OKLCH(L 0.65, C 0.076, H  83°)
#   - Rag Parchment  : #F5F0E8  OKLCH(L 0.96, C 0.012, H  80°)
#
# All derived accents obey a mineral-pigment chroma ceiling (C <= 0.09),
# equal perceptual lightness bands (L 0.64-0.71 dark, L 0.44-0.52 light),
# and verified WCAG AA+ contrast on their respective primary canvases.
let
  dark = {
    bgVoid = "#101610";
    bgDeep = "#18221A";
    bgField = "#26352A";
    bgElev = "#344136";
    bgMuted = "#4D554B";

    fg = "#F5F0E8";
    fgMuted = "#D8D0C1";
    fgDim = "#9EA59B";

    brass = "#A68B58";
    brassBright = "#BFA676";
    green = "#7AA583";
    greenBright = "#93BA9B";
    red = "#BE746C";
    redBright = "#CF8B84";
    cyan = "#78ACB4";
    cyanBright = "#91C0C7";
    blue = "#7298AF";
    blueBright = "#8BAFC4";
    magenta = "#A97F9B";
    magentaBright = "#BE98B2";
  };

  light = {
    bgField = "#F5F0E8";
    bgBone = "#EBE4D7";
    bgVellum = "#D8D0C1";
    bgMuted = "#C6BDAE";

    fg = "#29231C";
    fgMuted = "#645C53";
    fgDim = "#867D72";

    brass = "#816420";
    brassBright = "#9A7A32";
    green = "#396044";
    greenBright = "#4E7A5A";
    pine = "#26352A";
    red = "#853B36";
    redBright = "#9C4F4A";
    cyan = "#31646B";
    cyanBright = "#447C84";
    blue = "#35576C";
    blueBright = "#496F87";
    magenta = "#704564";
    magentaBright = "#87587A";
  };

  stripHash = s: builtins.substring 1 6 s;

  # Quickshell single-source palette JSON (dark + light surfaces, accents, and humor tokens).
  quickshellPalette = {
    dark = {
      mode = "dark";
      bg = dark.bgDeep;
      bgVoid = dark.bgVoid;
      bgField = dark.bgField;
      bgElev = dark.bgElev;
      bgMuted = dark.bgMuted;
      glass = "#26352A";
      ink = dark.fg;
      muted = dark.fgMuted;
      dim = dark.fgDim;
      accent = dark.brass;
      accentBright = dark.brassBright;
      onAccent = dark.bgVoid;
      sage = dark.green;
      slate = dark.blue;
      seal = dark.red;
      teal = dark.cyan;
      magenta = dark.magenta;
      border = dark.brass;
      borderInactive = dark.bgMuted;
      humorHot = dark.red;
      humorCold = dark.blue;
      humorWet = dark.cyan;
      humorDry = dark.brass;
    };
    light = {
      mode = "light";
      bg = light.bgField;
      bgVoid = light.bgBone;
      bgField = light.bgField;
      bgElev = light.bgBone;
      bgMuted = light.bgVellum;
      glass = "#EBE4D7";
      ink = light.fg;
      muted = light.fgMuted;
      dim = light.fgDim;
      accent = light.pine;
      accentBright = light.brass;
      onAccent = light.bgField;
      sage = light.green;
      slate = light.blue;
      seal = light.red;
      teal = light.cyan;
      magenta = light.magenta;
      border = light.pine;
      borderInactive = light.bgMuted;
      humorHot = light.red;
      humorCold = light.blue;
      humorWet = light.cyan;
      humorDry = light.brass;
    };
  };

  ghosttyThemes = {
    dark = ''
      background = ${dark.bgDeep}
      foreground = ${dark.fg}
      cursor-color = ${dark.brass}
      cursor-text = ${dark.bgVoid}
      selection-background = ${dark.bgElev}
      selection-foreground = ${dark.fg}
      palette = 0=${dark.bgVoid}
      palette = 1=${dark.red}
      palette = 2=${dark.green}
      palette = 3=${dark.brass}
      palette = 4=${dark.blue}
      palette = 5=${dark.magenta}
      palette = 6=${dark.cyan}
      palette = 7=${dark.fgMuted}
      palette = 8=${dark.bgMuted}
      palette = 9=${dark.redBright}
      palette = 10=${dark.greenBright}
      palette = 11=${dark.brassBright}
      palette = 12=${dark.blueBright}
      palette = 13=${dark.magentaBright}
      palette = 14=${dark.cyanBright}
      palette = 15=${dark.fg}
    '';
    light = ''
      background = ${light.bgField}
      foreground = ${light.fg}
      cursor-color = ${light.pine}
      cursor-text = ${light.bgField}
      selection-background = ${light.bgVellum}
      selection-foreground = ${light.fg}
      palette = 0=${light.fg}
      palette = 1=${light.red}
      palette = 2=${light.green}
      palette = 3=${light.brass}
      palette = 4=${light.blue}
      palette = 5=${light.magenta}
      palette = 6=${light.cyan}
      palette = 7=${light.bgVellum}
      palette = 8=${light.fgMuted}
      palette = 9=${light.redBright}
      palette = 10=${light.greenBright}
      palette = 11=${light.brassBright}
      palette = 12=${light.blueBright}
      palette = 13=${light.magentaBright}
      palette = 14=${light.cyanBright}
      palette = 15=${light.bgField}
    '';
  };

  btopThemes = {
    dark = ''
      theme[main_bg]="${dark.bgDeep}"
      theme[main_fg]="${dark.fg}"
      theme[title]="${dark.brass}"
      theme[hi_fg]="${dark.brassBright}"
      theme[selected_bg]="${dark.brass}"
      theme[selected_fg]="${dark.bgVoid}"
      theme[inactive_fg]="${dark.fgDim}"
      theme[graph_text]="${dark.fgMuted}"
      theme[meter_bg]="${dark.bgElev}"
      theme[proc_misc]="${dark.cyan}"
      theme[cpu_box]="${dark.brass}"
      theme[mem_box]="${dark.green}"
      theme[net_box]="${dark.blue}"
      theme[proc_box]="${dark.bgMuted}"
      theme[div_line]="${dark.bgMuted}"
      theme[temp_start]="${dark.green}"
      theme[temp_mid]="${dark.brass}"
      theme[temp_end]="${dark.red}"
      theme[cpu_start]="${dark.green}"
      theme[cpu_mid]="${dark.brass}"
      theme[cpu_end]="${dark.red}"
      theme[free_start]="${dark.green}"
      theme[free_mid]="${dark.cyan}"
      theme[free_end]="${dark.blue}"
      theme[cached_start]="${dark.cyan}"
      theme[cached_mid]="${dark.blue}"
      theme[cached_end]="${dark.magenta}"
      theme[available_start]="${dark.green}"
      theme[available_mid]="${dark.brass}"
      theme[available_end]="${dark.red}"
      theme[used_start]="${dark.brass}"
      theme[used_mid]="${dark.red}"
      theme[used_end]="${dark.redBright}"
      theme[download_start]="${dark.cyan}"
      theme[download_mid]="${dark.blue}"
      theme[download_end]="${dark.magenta}"
      theme[upload_start]="${dark.green}"
      theme[upload_mid]="${dark.brass}"
      theme[upload_end]="${dark.red}"
    '';
    light = ''
      theme[main_bg]="${light.bgField}"
      theme[main_fg]="${light.fg}"
      theme[title]="${light.pine}"
      theme[hi_fg]="${light.brass}"
      theme[selected_bg]="${light.pine}"
      theme[selected_fg]="${light.bgField}"
      theme[inactive_fg]="${light.fgDim}"
      theme[graph_text]="${light.fgMuted}"
      theme[meter_bg]="${light.bgBone}"
      theme[proc_misc]="${light.cyan}"
      theme[cpu_box]="${light.pine}"
      theme[mem_box]="${light.green}"
      theme[net_box]="${light.blue}"
      theme[proc_box]="${light.bgMuted}"
      theme[div_line]="${light.bgMuted}"
      theme[temp_start]="${light.green}"
      theme[temp_mid]="${light.brass}"
      theme[temp_end]="${light.red}"
      theme[cpu_start]="${light.green}"
      theme[cpu_mid]="${light.brass}"
      theme[cpu_end]="${light.red}"
      theme[free_start]="${light.green}"
      theme[free_mid]="${light.cyan}"
      theme[free_end]="${light.blue}"
      theme[cached_start]="${light.cyan}"
      theme[cached_mid]="${light.blue}"
      theme[cached_end]="${light.magenta}"
      theme[available_start]="${light.green}"
      theme[available_mid]="${light.brass}"
      theme[available_end]="${light.red}"
      theme[used_start]="${light.brass}"
      theme[used_mid]="${light.red}"
      theme[used_end]="${light.redBright}"
      theme[download_start]="${light.cyan}"
      theme[download_mid]="${light.blue}"
      theme[download_end]="${light.magenta}"
      theme[upload_start]="${light.green}"
      theme[upload_mid]="${light.brass}"
      theme[upload_end]="${light.red}"
    '';
  };

  gtk3Css = {
    dark = ''
      @define-color theme_bg_color ${dark.bgDeep};
      @define-color theme_fg_color ${dark.fg};
      @define-color theme_base_color ${dark.bgVoid};
      @define-color theme_text_color ${dark.fg};
      @define-color theme_selected_bg_color ${dark.brass};
      @define-color theme_selected_fg_color ${dark.bgVoid};
      @define-color insensitive_bg_color ${dark.bgDeep};
      @define-color insensitive_fg_color ${dark.fgDim};
      @define-color insensitive_base_color ${dark.bgDeep};
      @define-color theme_unfocused_bg_color ${dark.bgDeep};
      @define-color theme_unfocused_fg_color ${dark.fgMuted};
      @define-color theme_unfocused_base_color ${dark.bgVoid};
      @define-color theme_unfocused_text_color ${dark.fgMuted};
      @define-color theme_unfocused_selected_bg_color ${dark.bgElev};
      @define-color theme_unfocused_selected_fg_color ${dark.fg};
      @define-color borders ${dark.bgMuted};
      @define-color unfocused_borders ${dark.bgElev};
      @define-color warning_color ${dark.brass};
      @define-color error_color ${dark.red};
      @define-color success_color ${dark.green};

      window, dialog, .background {
        background-color: ${dark.bgDeep};
        color: ${dark.fg};
      }
      headerbar, .titlebar, menubar, toolbar, actionbar {
        background-color: ${dark.bgVoid};
        background-image: none;
        color: ${dark.fg};
        border-color: ${dark.bgMuted};
        box-shadow: none;
      }
      scrolledwindow, viewport, list, .view, treeview.view, iconview.view, textview text {
        background-color: ${dark.bgVoid};
        color: ${dark.fg};
      }
      treeview.view header button {
        background-color: ${dark.bgField};
        background-image: none;
        color: ${dark.brass};
        border-color: ${dark.bgMuted};
      }
      treeview.view:selected, treeview.view:selected:focus,
      list row:selected, row:selected, selection {
        background-color: ${dark.brass};
        color: ${dark.bgVoid};
      }
      notebook > header {
        background-color: ${dark.bgVoid};
        border-color: ${dark.bgMuted};
      }
      notebook > header tab {
        background-color: ${dark.bgVoid};
        color: ${dark.fgDim};
        border-color: transparent;
      }
      notebook > header tab:checked {
        background-color: ${dark.bgField};
        color: ${dark.brass};
        border-bottom: 2px solid ${dark.brass};
      }
      notebook > stack {
        background-color: ${dark.bgDeep};
      }
      button {
        background-color: ${dark.bgField};
        background-image: none;
        color: ${dark.fg};
        border: 1px solid ${dark.bgMuted};
        border-radius: 2px;
        box-shadow: none;
      }
      button:hover {
        background-color: ${dark.bgElev};
        border-color: ${dark.brass};
      }
      button:checked, button:active, button.suggested-action {
        background-color: ${dark.brass};
        color: ${dark.bgVoid};
        border-color: ${dark.brass};
      }
      entry, spinbutton, combobox button {
        background-color: ${dark.bgVoid};
        color: ${dark.fg};
        border: 1px solid ${dark.bgMuted};
        border-radius: 2px;
      }
      entry:focus {
        border-color: ${dark.brass};
      }
      scale trough, progressbar trough {
        background-color: ${dark.bgVoid};
        border: 1px solid ${dark.bgMuted};
      }
      scale highlight, progressbar progress {
        background-color: ${dark.brass};
      }
      scale slider {
        background-color: ${dark.fg};
        border: 1px solid ${dark.brass};
      }
      menu, popover, popover.background {
        background-color: ${dark.bgField};
        color: ${dark.fg};
        border: 1px solid ${dark.brass};
        border-radius: 2px;
      }
      menuitem:hover {
        background-color: ${dark.brass};
        color: ${dark.bgVoid};
      }
      switch {
        background-color: ${dark.bgVoid};
        border: 1px solid ${dark.bgMuted};
      }
      switch:checked {
        background-color: ${dark.brass};
        border-color: ${dark.brass};
      }
      checkbutton check, radiobutton radio {
        background-color: ${dark.bgVoid};
        border: 1px solid ${dark.bgMuted};
      }
      checkbutton check:checked, radiobutton radio:checked {
        background-color: ${dark.brass};
        color: ${dark.bgVoid};
        border-color: ${dark.brass};
      }
      scrollbar slider {
        background-color: ${dark.bgMuted};
        border-radius: 2px;
      }
      scrollbar slider:hover {
        background-color: ${dark.brass};
      }
    '';
    light = ''
      @define-color theme_bg_color ${light.bgField};
      @define-color theme_fg_color ${light.fg};
      @define-color theme_base_color ${light.bgField};
      @define-color theme_text_color ${light.fg};
      @define-color theme_selected_bg_color ${light.pine};
      @define-color theme_selected_fg_color ${light.bgField};
      @define-color insensitive_bg_color ${light.bgBone};
      @define-color insensitive_fg_color ${light.fgDim};
      @define-color insensitive_base_color ${light.bgBone};
      @define-color theme_unfocused_bg_color ${light.bgField};
      @define-color theme_unfocused_fg_color ${light.fgMuted};
      @define-color theme_unfocused_base_color ${light.bgField};
      @define-color theme_unfocused_text_color ${light.fgMuted};
      @define-color theme_unfocused_selected_bg_color ${light.bgVellum};
      @define-color theme_unfocused_selected_fg_color ${light.fg};
      @define-color borders ${light.bgMuted};
      @define-color unfocused_borders ${light.bgVellum};
      @define-color warning_color ${light.brass};
      @define-color error_color ${light.red};
      @define-color success_color ${light.green};

      window, dialog, .background {
        background-color: ${light.bgField};
        color: ${light.fg};
      }
      headerbar, .titlebar, menubar, toolbar, actionbar {
        background-color: ${light.bgBone};
        background-image: none;
        color: ${light.fg};
        border-color: ${light.bgMuted};
        box-shadow: none;
      }
      scrolledwindow, viewport, list, .view, treeview.view, iconview.view, textview text {
        background-color: ${light.bgField};
        color: ${light.fg};
      }
      treeview.view header button {
        background-color: ${light.bgBone};
        background-image: none;
        color: ${light.pine};
        border-color: ${light.bgMuted};
      }
      treeview.view:selected, treeview.view:selected:focus,
      list row:selected, row:selected, selection {
        background-color: ${light.pine};
        color: ${light.bgField};
      }
      notebook > header {
        background-color: ${light.bgBone};
        border-color: ${light.bgMuted};
      }
      notebook > header tab {
        background-color: ${light.bgBone};
        color: ${light.fgDim};
        border-color: transparent;
      }
      notebook > header tab:checked {
        background-color: ${light.bgField};
        color: ${light.pine};
        border-bottom: 2px solid ${light.pine};
      }
      notebook > stack {
        background-color: ${light.bgField};
      }
      button {
        background-color: ${light.bgBone};
        background-image: none;
        color: ${light.fg};
        border: 1px solid ${light.bgMuted};
        border-radius: 2px;
        box-shadow: none;
      }
      button:hover {
        background-color: ${light.bgVellum};
        border-color: ${light.pine};
      }
      button:checked, button:active, button.suggested-action {
        background-color: ${light.pine};
        color: ${light.bgField};
        border-color: ${light.pine};
      }
      entry, spinbutton, combobox button {
        background-color: ${light.bgField};
        color: ${light.fg};
        border: 1px solid ${light.bgMuted};
        border-radius: 2px;
      }
      entry:focus {
        border-color: ${light.pine};
      }
      scale trough, progressbar trough {
        background-color: ${light.bgVellum};
        border: 1px solid ${light.bgMuted};
      }
      scale highlight, progressbar progress {
        background-color: ${light.pine};
      }
      scale slider {
        background-color: ${light.bgField};
        border: 1px solid ${light.pine};
      }
      menu, popover, popover.background {
        background-color: ${light.bgField};
        color: ${light.fg};
        border: 1px solid ${light.pine};
        border-radius: 2px;
      }
      menuitem:hover {
        background-color: ${light.pine};
        color: ${light.bgField};
      }
      switch {
        background-color: ${light.bgVellum};
        border: 1px solid ${light.bgMuted};
      }
      switch:checked {
        background-color: ${light.pine};
        border-color: ${light.pine};
      }
      checkbutton check, radiobutton radio {
        background-color: ${light.bgField};
        border: 1px solid ${light.bgMuted};
      }
      checkbutton check:checked, radiobutton radio:checked {
        background-color: ${light.pine};
        color: ${light.bgField};
        border-color: ${light.pine};
      }
      scrollbar slider {
        background-color: ${light.bgMuted};
        border-radius: 2px;
      }
      scrollbar slider:hover {
        background-color: ${light.pine};
      }
    '';
  };

  gtkCss = {
    dark = ''
      @define-color accent_color ${dark.brass};
      @define-color accent_bg_color ${dark.brass};
      @define-color accent_fg_color ${dark.bgVoid};
      @define-color window_bg_color ${dark.bgDeep};
      @define-color window_fg_color ${dark.fg};
      @define-color view_bg_color ${dark.bgDeep};
      @define-color view_fg_color ${dark.fg};
      @define-color headerbar_bg_color ${dark.bgVoid};
      @define-color headerbar_fg_color ${dark.fg};
      @define-color headerbar_border_color ${dark.bgMuted};
      @define-color sidebar_bg_color ${dark.bgVoid};
      @define-color sidebar_fg_color ${dark.fgMuted};
      @define-color card_bg_color ${dark.bgField};
      @define-color card_fg_color ${dark.fg};
      @define-color popover_bg_color ${dark.bgField};
      @define-color popover_fg_color ${dark.fg};
      @define-color dialog_bg_color ${dark.bgField};
      @define-color dialog_fg_color ${dark.fg};
      @define-color destructive_bg_color ${dark.red};
      @define-color destructive_fg_color ${dark.bgVoid};
      window, headerbar, button, entry, popover > contents, listview row {
        border-radius: 2px;
      }
    '';
    light = ''
      @define-color accent_color ${light.pine};
      @define-color accent_bg_color ${light.pine};
      @define-color accent_fg_color ${light.bgField};
      @define-color window_bg_color ${light.bgField};
      @define-color window_fg_color ${light.fg};
      @define-color view_bg_color ${light.bgField};
      @define-color view_fg_color ${light.fg};
      @define-color headerbar_bg_color ${light.bgBone};
      @define-color headerbar_fg_color ${light.fg};
      @define-color headerbar_border_color ${light.bgMuted};
      @define-color sidebar_bg_color ${light.bgBone};
      @define-color sidebar_fg_color ${light.fgMuted};
      @define-color card_bg_color ${light.bgBone};
      @define-color card_fg_color ${light.fg};
      @define-color popover_bg_color ${light.bgField};
      @define-color popover_fg_color ${light.fg};
      @define-color dialog_bg_color ${light.bgField};
      @define-color dialog_fg_color ${light.fg};
      @define-color destructive_bg_color ${light.red};
      @define-color destructive_fg_color ${light.bgField};
      window, headerbar, button, entry, popover > contents, listview row {
        border-radius: 2px;
      }
    '';
  };

  hyprColors = {
    dark = ''
      hl.config({
        general = {
          col = {
            active_border   = "rgb(${stripHash dark.brass})",
            inactive_border = "rgb(${stripHash dark.bgMuted})",
          },
        },
        group = {
          col = {
            border_active   = "rgb(${stripHash dark.brass})",
            border_inactive = "rgb(${stripHash dark.bgMuted})",
          },
        },
      })
    '';
    light = ''
      hl.config({
        general = {
          col = {
            active_border   = "rgb(${stripHash light.pine})",
            inactive_border = "rgb(${stripHash light.bgMuted})",
          },
        },
        group = {
          col = {
            border_active   = "rgb(${stripHash light.pine})",
            border_inactive = "rgb(${stripHash light.bgMuted})",
          },
        },
      })
    '';
  };

  mkZedStyle =
    {
      bg,
      surface,
      elev,
      border,
      borderFocused,
      fg,
      fgMuted,
      fgDim,
      accent,
      green,
      greenBright,
      red,
      redBright,
      yellow,
      yellowBright,
      blue,
      blueBright,
      magenta,
      magentaBright,
      cyan,
      cyanBright,
      termBlack,
      termBlackBright,
      termWhite,
      termWhiteBright,
      selection,
    }:
    {
      "border" = border;
      "border.variant" = border;
      "border.focused" = borderFocused;
      "border.selected" = borderFocused;
      "border.transparent" = "#00000000";
      "border.disabled" = border;

      "elevated_surface.background" = elev;
      "surface.background" = surface;
      "background" = bg;

      "element.background" = surface;
      "element.hover" = elev;
      "element.active" = selection;
      "element.selected" = selection;
      "element.disabled" = surface;

      "drop_target.background" = "${accent}28";
      "ghost_element.background" = "#00000000";
      "ghost_element.hover" = elev;
      "ghost_element.active" = selection;
      "ghost_element.selected" = selection;
      "ghost_element.disabled" = "#00000000";

      "text" = fg;
      "text.muted" = fgMuted;
      "text.placeholder" = fgDim;
      "text.disabled" = fgDim;
      "text.accent" = accent;

      "icon" = fg;
      "icon.muted" = fgMuted;
      "icon.disabled" = fgDim;
      "icon.placeholder" = fgDim;
      "icon.accent" = accent;

      "status_bar.background" = surface;
      "title_bar.background" = surface;
      "title_bar.inactive_background" = surface;
      "toolbar.background" = bg;
      "tab_bar.background" = surface;
      "tab.inactive_background" = surface;
      "tab.active_background" = bg;
      "search.match_background" = "${yellow}40";
      "panel.background" = surface;
      "panel.focused_border" = borderFocused;
      "pane.focused_border" = borderFocused;
      "scrollbar.thumb.background" = "${fgDim}44";
      "scrollbar.thumb.hover_background" = "${fgMuted}66";
      "scrollbar.thumb.border" = "#00000000";
      "scrollbar.track.background" = "#00000000";
      "scrollbar.track.border" = border;

      "editor.foreground" = fg;
      "editor.background" = bg;
      "editor.gutter.background" = bg;
      "editor.subheader.background" = surface;
      "editor.active_line.background" = "${elev}70";
      "editor.highlighted_line.background" = "${elev}99";
      "editor.line_number" = fgDim;
      "editor.active_line_number" = accent;
      "editor.invisible" = "${fgDim}66";
      "editor.wrap_guide" = "${border}66";
      "editor.active_wrap_guide" = border;
      "editor.document_highlight.read_background" = "${blue}28";
      "editor.document_highlight.write_background" = "${yellow}33";

      "terminal.background" = bg;
      "terminal.foreground" = fg;
      "terminal.bright_foreground" = fg;
      "terminal.dim_foreground" = fgMuted;
      "terminal.ansi.black" = termBlack;
      "terminal.ansi.bright_black" = termBlackBright;
      "terminal.ansi.red" = red;
      "terminal.ansi.bright_red" = redBright;
      "terminal.ansi.green" = green;
      "terminal.ansi.bright_green" = greenBright;
      "terminal.ansi.yellow" = yellow;
      "terminal.ansi.bright_yellow" = yellowBright;
      "terminal.ansi.blue" = blue;
      "terminal.ansi.bright_blue" = blueBright;
      "terminal.ansi.magenta" = magenta;
      "terminal.ansi.bright_magenta" = magentaBright;
      "terminal.ansi.cyan" = cyan;
      "terminal.ansi.bright_cyan" = cyanBright;
      "terminal.ansi.white" = termWhite;
      "terminal.ansi.bright_white" = termWhiteBright;

      "link_text.hover" = blue;
      "conflict" = red;
      "conflict.background" = "${red}22";
      "conflict.border" = red;
      "created" = green;
      "created.background" = "${green}22";
      "created.border" = green;
      "deleted" = red;
      "deleted.background" = "${red}22";
      "deleted.border" = red;
      "error" = red;
      "error.background" = "${red}22";
      "error.border" = red;
      "hidden" = fgDim;
      "hint" = cyan;
      "hint.background" = "${cyan}20";
      "hint.border" = cyan;
      "ignored" = fgDim;
      "info" = blue;
      "info.background" = "${blue}22";
      "info.border" = blue;
      "modified" = yellow;
      "modified.background" = "${yellow}22";
      "modified.border" = yellow;
      "predictive" = fgDim;
      "renamed" = cyan;
      "success" = green;
      "success.background" = "${green}22";
      "success.border" = green;
      "unreachable" = fgDim;
      "warning" = yellow;
      "warning.background" = "${yellow}22";
      "warning.border" = yellow;

      "players" = [
        {
          cursor = accent;
          background = accent;
          selection = "${selection}99";
        }
      ];

      "syntax" = {
        attribute = { color = cyan; };
        boolean = { color = yellow; };
        comment = {
          color = fgDim;
          font_style = "italic";
        };
        "comment.doc" = {
          color = fgMuted;
          font_style = "italic";
        };
        constant = { color = yellow; };
        constructor = { color = cyan; };
        embedded = { color = fg; };
        emphasis = { font_style = "italic"; };
        "emphasis.strong" = { font_weight = 700; };
        enum = { color = cyan; };
        function = { color = yellow; };
        hint = { color = fgDim; };
        keyword = { color = magenta; };
        label = { color = blue; };
        link_text = { color = blue; };
        link_uri = { color = cyan; };
        number = { color = yellow; };
        operator = { color = fgMuted; };
        predictive = { color = fgDim; };
        preproc = { color = magenta; };
        primary = { color = fg; };
        property = { color = cyan; };
        punctuation = { color = fgMuted; };
        "punctuation.bracket" = { color = fgMuted; };
        "punctuation.delimiter" = { color = fgMuted; };
        "punctuation.list_marker" = { color = accent; };
        "punctuation.special" = { color = red; };
        string = { color = green; };
        "string.escape" = { color = yellow; };
        "string.regex" = { color = red; };
        "string.special" = { color = cyan; };
        "string.special.symbol" = { color = yellow; };
        tag = { color = red; };
        "text.literal" = { color = green; };
        title = {
          color = accent;
          font_weight = 700;
        };
        type = { color = cyan; };
        variable = { color = fg; };
        "variable.special" = { color = red; };
        variant = { color = blue; };
      };
    };

  t3Theme = {
    version = 1;
    name = "Apsis";
    appearance = "dark";
    canvas = dark.bgDeep;
    accent = dark.brass;
    colors = {
      canvas = dark.bgDeep;
      chrome = dark.bgVoid;
      toolbar = dark.bgVoid;
      toolbarForeground = dark.fg;
      toolbarBorder = dark.bgMuted;
      toolbarControl = dark.bgField;
      toolbarControlForeground = dark.fg;
      toolbarControlHover = dark.bgElev;
      surface = dark.bgDeep;
      surfaceRaised = dark.bgField;
      surfaceOverlay = dark.bgElev;
      text = dark.fg;
      textMuted = dark.fgMuted;
      border = dark.bgMuted;
      input = dark.bgVoid;
      focus = dark.brass;
      accent = dark.brass;
      accentForeground = dark.bgVoid;
      accentSurface = dark.bgField;
      accentSurfaceForeground = dark.brassBright;
      secondary = dark.bgField;
      secondaryForeground = dark.fg;
      muted = dark.bgField;
      mutedForeground = dark.fgDim;
      placeholder = dark.fgDim;
      secondaryLabel = dark.fgDim;
      iconMuted = dark.fgDim;
      error = dark.red;
      errorForeground = dark.bgVoid;
      errorSurface = "#2E1E1C";
      warning = dark.brassBright;
      warningForeground = dark.bgVoid;
      warningSurface = "#2E281B";
      update = dark.blue;
      updateForeground = dark.bgVoid;
      updateSurface = "#1C2A31";
      messageSurface = dark.bgField;
      messageForeground = dark.fg;
      messageAction = dark.bgElev;
      messageActionForeground = dark.fg;
      messageActionHover = dark.bgMuted;
      codeBackground = dark.bgVoid;
      codeForeground = dark.fg;
      searchMatchBackground = "#3F3722";
      searchMatchForeground = dark.fg;
      searchMatchActiveBackground = dark.brass;
      searchMatchActiveForeground = dark.bgVoid;
      sidebar = dark.bgVoid;
      sidebarForeground = dark.fg;
      sidebarMutedForeground = dark.fgDim;
      sidebarControlSurface = dark.bgDeep;
      sidebarRowHover = "#1E2B21";
      sidebarRowActive = dark.bgField;
      sidebarRowSelected = dark.bgElev;
      sidebarBorder = dark.bgElev;
      terminalBackground = dark.bgVoid;
      terminalForeground = dark.fg;
      terminalCursor = dark.brass;
      terminalSelection = dark.bgElev;
      terminalScrollbar = dark.bgMuted;
      terminalScrollbarHover = dark.brass;
    };
    variants = {
      light = {
        canvas = light.bgField;
        chrome = light.bgBone;
        toolbar = light.bgBone;
        toolbarForeground = light.fg;
        toolbarBorder = light.bgMuted;
        toolbarControl = light.bgField;
        toolbarControlForeground = light.fg;
        toolbarControlHover = light.bgVellum;
        surface = light.bgField;
        surfaceRaised = light.bgBone;
        surfaceOverlay = light.bgField;
        text = light.fg;
        textMuted = light.fgMuted;
        border = light.bgMuted;
        input = light.bgField;
        focus = light.pine;
        accent = light.pine;
        accentForeground = light.bgField;
        accentSurface = light.bgBone;
        accentSurfaceForeground = light.pine;
        secondary = light.bgBone;
        secondaryForeground = light.fg;
        muted = light.bgBone;
        mutedForeground = light.fgMuted;
        placeholder = light.fgDim;
        secondaryLabel = light.fgDim;
        iconMuted = light.fgMuted;
        error = light.red;
        errorForeground = light.bgField;
        errorSurface = "#EFE2DF";
        warning = light.brass;
        warningForeground = light.bgField;
        warningSurface = "#EFE9D8";
        update = light.blue;
        updateForeground = light.bgField;
        updateSurface = "#E2E9EC";
        messageSurface = light.bgBone;
        messageForeground = light.fg;
        messageAction = light.bgVellum;
        messageActionForeground = light.fg;
        messageActionHover = light.bgMuted;
        codeBackground = light.bgBone;
        codeForeground = light.fg;
        searchMatchBackground = "#E4D8B9";
        searchMatchForeground = light.fg;
        searchMatchActiveBackground = light.pine;
        searchMatchActiveForeground = light.bgField;
        sidebar = light.bgBone;
        sidebarForeground = light.fg;
        sidebarMutedForeground = light.fgMuted;
        sidebarControlSurface = light.bgField;
        sidebarRowHover = "#E3DACB";
        sidebarRowActive = light.bgVellum;
        sidebarRowSelected = light.bgVellum;
        sidebarBorder = light.bgMuted;
        terminalBackground = light.bgField;
        terminalForeground = light.fg;
        terminalCursor = light.pine;
        terminalSelection = light.bgVellum;
        terminalScrollbar = light.bgMuted;
        terminalScrollbarHover = light.pine;
      };
    };
    css = ''
      /* Apsis gilt/pine hairline accents (preserve native T3 Code squircle geometry) */
      .dark [data-slot="composer-host"] {
        border-color: rgba(166, 139, 88, 0.45) !important;
      }
      :root:not(.dark) [data-slot="composer-host"] {
        border-color: rgba(38, 53, 42, 0.40) !important;
      }
      .dark [data-user-message-bubble] {
        border: 1px solid rgba(166, 139, 88, 0.35) !important;
      }
      :root:not(.dark) [data-user-message-bubble] {
        border: 1px solid rgba(38, 53, 42, 0.25) !important;
      }
    '';
  };

  zedTheme = {
    "$schema" = "https://zed.dev/schema/themes/v0.2.0.json";
    name = "Apsis";
    author = "Julian Leventhal-Hicks";
    themes = [
      {
        name = "Apsis Dark";
        appearance = "dark";
        style = mkZedStyle {
          bg = dark.bgDeep;
          surface = dark.bgVoid;
          elev = dark.bgField;
          border = dark.bgMuted;
          borderFocused = dark.brass;
          fg = dark.fg;
          fgMuted = dark.fgMuted;
          fgDim = dark.fgDim;
          accent = dark.brass;
          green = dark.green;
          greenBright = dark.greenBright;
          red = dark.red;
          redBright = dark.redBright;
          yellow = dark.brass;
          yellowBright = dark.brassBright;
          blue = dark.blue;
          blueBright = dark.blueBright;
          magenta = dark.magenta;
          magentaBright = dark.magentaBright;
          cyan = dark.cyan;
          cyanBright = dark.cyanBright;
          termBlack = dark.bgVoid;
          termBlackBright = dark.bgMuted;
          termWhite = dark.fgMuted;
          termWhiteBright = dark.fg;
          selection = dark.bgElev;
        };
      }
      {
        name = "Apsis Light";
        appearance = "light";
        style = mkZedStyle {
          bg = light.bgField;
          surface = light.bgBone;
          elev = light.bgVellum;
          border = light.bgVellum;
          borderFocused = light.pine;
          fg = light.fg;
          fgMuted = light.fgMuted;
          fgDim = light.fgDim;
          accent = light.pine;
          green = light.green;
          greenBright = light.greenBright;
          red = light.red;
          redBright = light.redBright;
          yellow = light.brass;
          yellowBright = light.brassBright;
          blue = light.blue;
          blueBright = light.blueBright;
          magenta = light.magenta;
          magentaBright = light.magentaBright;
          cyan = light.cyan;
          cyanBright = light.cyanBright;
          termBlack = light.fg;
          termBlackBright = light.fgMuted;
          termWhite = light.bgVellum;
          termWhiteBright = light.bgField;
          selection = light.bgVellum;
        };
      }
    ];
  };

  zenUserChrome = ''
    /* Apsis Adaptive Vertical Tab Rail — Dark (Georgian Paint / Smoked Cypress) */
    :root {
      --zen-main-browser-background: #141E16 !important;
      --zen-primary-color: ${dark.brass} !important;
      --lwt-accent-color: #141E16 !important;
      --toolbar-bgcolor: ${dark.bgVoid} !important;
      --toolbar-color: ${dark.fg} !important;
      --tab-selected-bgcolor: ${dark.bgField} !important;
      --tab-selected-textcolor: ${dark.fg} !important;
    }

    /* Apsis Adaptive Vertical Tab Rail — Light (Rag Parchment / Archival Bone) */
    @media (prefers-color-scheme: light) {
      :root {
        --zen-main-browser-background: ${light.bgBone} !important;
        --zen-primary-color: ${light.pine} !important;
        --lwt-accent-color: ${light.bgBone} !important;
        --toolbar-bgcolor: ${light.bgBone} !important;
        --toolbar-color: ${light.fg} !important;
        --tab-selected-bgcolor: ${light.pine} !important;
        --tab-selected-textcolor: ${light.bgField} !important;
      }
    }

    .tabbrowser-tab[selected="true"] .tab-background {
      background-color: var(--tab-selected-bgcolor) !important;
      border: 1px solid var(--zen-primary-color) !important;
      border-radius: 2px !important;
    }
  '';
in
{
  inherit
    dark
    light
    quickshellPalette
    ghosttyThemes
    btopThemes
    gtk3Css
    gtkCss
    hyprColors
    t3Theme
    zedTheme
    zenUserChrome
    ;
}

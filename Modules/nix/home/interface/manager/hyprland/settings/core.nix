{
  apps,
  keyboard,
  ...
}: let
  inherit
    (apps.legacy)
    browser
    editor
    explorer
    launcher
    terminal
    ;
in {
  "$MOD" = keyboard.mod;
  "$BROWSER" = browser.primary.command or "";
  "$BROWSER_SEC" = browser.secondary.command or "";
  "$VISUAL" = editor.primary.command or "";
  "$VISUAL_SEC" = editor.secondary.command or "";
  "$FILE_MANAGER" = explorer.primary.command or "";
  "$FILE_MANAGER_SEC" = explorer.secondary.command or "";
  "$LAUNCHER" = launcher.primary.command or "";
  "$LAUNCHER_SEC" = launcher.secondary.command or "";
  "$TERMINAL" = terminal.primary.command or "";
  "$TERMINAL_SEC" = terminal.secondary.command or "";

  env = ["XDG_CURRENT_DESKTOP,Hyprland"];
  general = {
    # sensitivity = 0.2;

    # gaps_in = 4;
    # gaps_out = 4;
    # border_size = 1;
    # allow_tearing = true;
    # resize_on_border = true;

    # layout = "dwindle";

    # "col.active_border" = "rgba(88888888)";
    # "col.inactive_border" = "rgba(00000088)";
  };

  debug = {
    # disable_logs = false;
  };

  decoration = {
    # rounding = 4;
    # blur = {
    #   enabled = true;
    #   brightness = 1.0;
    #   contrast = 1.0;
    #   noise = 2.0e-2;

    #   passes = 3;
    #   size = 10;
    # };

    # drop_shadow = true;
    # shadow_ignore_window = true;
    # shadow_offset = "0 2";
    # shadow_range = 20;
    # shadow_render_power = 3;
    # "col.shadow" = "rgba(00000055)";
  };

  animations = {
    # enabled = true;
    # animation = [
    #   "border, 1, 2, default"
    #   "fade, 1, 4, default"
    #   "windows, 1, 3, default, popin 80%"
    #   "workspaces, 1, 2, default, slide"
    # ];
  };

  group = {
    # groupbar = {
    #   font_size = 16;
    #   gradients = false;
    # };

    # "col.border_active" = "rgba(${c.color_accent_primary}88);";
    # "col.border_inactive" = "rgba(${c.color_accent_primary_variant}88)";
  };

  dwindle = {
    smart_split = false;
    split_width_multiplier = 0.11;
    # pseudotile = 0;
    # force_split = 2;
    # preserve_split = 1;
    # default_split_ratio = 1.3;
  };

  master = {
    # new_is_master = false;
    # new_on_top = false;
    # no_gaps_when_only = false;
    # orientation = "top";
    # mfact = 0.6;
    # always_center_master = false;
  };

  misc = {
    #~@ Disable auto polling for config file changes
    # disable_autoreload = true;

    # force_default_wallpaper = 0;

    #~@ Disable dragging animation
    # animate_mouse_windowdragging = false;

    #~@ Enable variable refresh rate (effective depending on hardware)
    # vrr = 1;

    #~@ We do, in fact, want direct scanout
    # no_direct_scanout = false;
  };
}

{__, ...}: let
  # ── Library functions (everything used below is inherited here) ────────────
  inherit (__.attrsets.construction) listToAttrs nameValuePair optionalAttrs;
  inherit (__.lists.aggregation) foldl';
  inherit (__.lists.construction) concatLists;
  inherit (__.lists.transformation) imap0;

  # ── Tunables: change a value here and it propagates everywhere it is used ──
  # Colours
  accent = "primary";
  surface = "surfaceText";
  shadowColor = "#000000";

  # Scale
  maximiseWidgetIcons = true;
  maximiseWidgetText = true;
  fontScale = 1;
  iconScale = 1.2;

  # Shared
  screens = ["all"];
  transparency = 1;
  borderThickness = 1;

  # Which bars are enabled.
  # The dock sits at position 1 (bottom), so the bottom bar is off by default
  # to avoid the two colliding. Flip it here if you want both.
  mainBarEnabled = true;
  rightBarEnabled = false;
  bottomBarEnabled = false;
  leftBarEnabled = true;

  # Bar geometry
  barSpacing = 0;
  barInnerPadding = -8;
  barBottomGap = 0;
  barWidgetPadding = 8;
  gothRadius = 32;
  popupGap = 4; # only used while popupGapsAuto = false
  popupGapsAuto = true;

  # Bar border / outline
  barBorderOpacity = 0.25;
  barOutlineColor = accent;
  barOutlineOpacity = 1;

  # Bar behaviour
  autoHideDelay = 250;
  hoverPopoutDelay = 150;
  scrollX = "focusWindow";
  scrollY = "workspace";

  # Bar shadow
  shadowOpacity = 60;

  # Main bar specifics
  mainOutlineColor = surface;
  mainOutlineOpacity = 0.28;
  islandCornerRadius = 34;
  middleClick = "spotlight";

  # Opacity
  floatingBackgroundOpacity = 0.85;
  floatingForegroundOpacity = 0.90;
  popupOpacity = 0.85;

  # Dock
  dockIconSize = 32;
  dockSpacing = 10;
  dockBorderOpacity = 1;
  dockBorderThickness = 3;
  dockMagnificationScale = 170;

  # Controls
  controlColumns = 6;

  # ── Helpers ────────────────────────────────────────────────────────────────
  on = id: extra:
    {
      inherit id;
      enabled = true;
    }
    // extra;
  off = id: {
    inherit id;
    enabled = false;
  };
  simple = id: on id {};
  mkTrigger = t: {trigger = t;};
  dockWidget = id: widgetId: {
    enabled = true;
    inherit id widgetId;
  };

  tile = {
    id,
    col,
    row,
    w,
    small ? true,
  }:
    {
      inherit id col row w;
      enabled = true;
      h = 1;
    }
    // optionalAttrs small {small = true;};

  # ── Bars ───────────────────────────────────────────────────────────────────
  bars = let
    backup = {
      attachToScreenEdge = false;
      borderEnabled = false;
      gothCornersEnabled = false;
      shadowIntensity = 0;
      squareCorners = true;
    };

    defaults = {
      inherit maximiseWidgetIcons maximiseWidgetText fontScale iconScale;
      enabled = true;
      screenPreferences = screens;
      showOnLastDisplay = false;
      leftWidgets = [];
      centerWidgets = [];
      rightWidgets = [];

      spacing = barSpacing;
      innerPadding = barInnerPadding;
      bottomGap = barBottomGap;
      widgetPadding = barWidgetPadding;
      inherit transparency;
      widgetTransparency = transparency;
      squareCorners = false;
      noBackground = true;
      attachToScreenEdge = false;

      gothCornersEnabled = false;
      gothCornerRadiusOverride = true;
      gothCornerRadiusValue = gothRadius;

      borderEnabled = false;
      borderColor = surface;
      borderOpacity = barBorderOpacity;
      inherit borderThickness;
      widgetOutlineEnabled = false;
      widgetOutlineColor = barOutlineColor;
      widgetOutlineOpacity = barOutlineOpacity;
      widgetOutlineThickness = borderThickness;

      autoHide = false;
      autoHideStrict = true;
      inherit autoHideDelay;
      showOnWindowsOpen = true;
      openOnOverview = false;
      visible = true;
      maximizeDetection = true;
      useOverlayLayer = false;

      inherit popupGapsAuto;
      popupGapsManual = popupGap;
      hoverPopouts = true;
      scrollEnabled = true;
      scrollXBehavior = scrollX;
      scrollYBehavior = scrollY;

      shadowIntensity = 0;
      inherit shadowOpacity;
      shadowColorMode = "text";
      shadowCustomColor = shadowColor;

      followInterfaceStyle = true;
      widgetFollowInterfaceStyle = false;
    };

    alternatives =
      defaults
      // {
        autoHide = true;
        followInterfaceStyle = false;
        inherit hoverPopoutDelay;
        shadowDirectionMode = "inherit";
        shadowDirection = "top";
      };

    top = {
      id = "default";
      name = "Main Bar";
      enabled = mainBarEnabled;

      position = 0;
      showOnLastDisplay = true;
      leftWidgets = [focusedWindow workspaceSwitcher];
      centerWidgets = map simple ["music" "clock" "weather"];
      rightWidgets = [
        (simple "capsLockIndicator")
        (simple "privacyIndicator")
        (off "developerUtilities")
        systemTray
        (off "colorPicker")
        (simple "clipboard")
        (simple "notificationButton")
        controlCenterButton
      ];
      widgetOutlineColor = mainOutlineColor;
      widgetOutlineOpacity = mainOutlineOpacity;

      islandHomeCompactTight = false;
      inherit islandCornerRadius;
      islandHighContrast = false;
      islandNotificationExpand = true;
      islandNotificationBadgeClearOnOpen = true;
      islandSatelliteBackground = false;
      clickThrough = false;
      clickActionFollowMouse = true;
      middleClickAction = middleClick;
    };

    right = {
      id = "bar1789057563774";
      name = "Right Bar";
      enabled = rightBarEnabled;

      position = 3;
      centerWidgets = [(simple "battery")] ++ monitorWidgets;
    };

    bottom = {
      id = "bar1789058160987";
      name = "Bottom Bar";
      enabled = bottomBarEnabled;

      position = 1;
      leftWidgets = [(simple "music")];
      rightWidgets = [
        (simple "capsLockIndicator")
        (simple "privacyIndicator")
        (simple "notificationButton")
        (on "systemTray" {trayAutoOverflow = false;})
        (simple "notepadButton")
        (off "wallpaperDiscovery")
        (simple "screenRecorder")
        (simple "clipboard")
        (simple "showDesktop")
      ];
    };

    left = {
      id = "bar1789058162218";
      name = "Left Bar";
      enabled = leftBarEnabled;

      position = 2;
      autoHide = false;
      followInterfaceStyle = true;
      islandFloating = false;
      centerWidgets = [batteryDetailed] ++ monitorWidgets;
      rightWidgets = [
        (simple "colorPicker")
        (simple "developerUtilities")
        (simple "notepadButton")
      ];
    };

    # base // bar: per-bar values (id, name, position, widgets, ...) win.
    mkConfig = base: bar: base // bar;

    configs = [
      (mkConfig defaults top)
      (mkConfig alternatives right)
      (mkConfig alternatives bottom)
      (mkConfig alternatives left)
    ];

    backups = listToAttrs (map (b: nameValuePair b.id backup) configs);

    padding = {
      shared = 0;
      sync = true;
    };
  in {inherit backups configs padding;};

  # ── Dock ───────────────────────────────────────────────────────────────────
  docks = let
    default = {
      id = "dock";
      name = "Dock";
      enabled = true;
      screenPreferences = screens;
      showOnLastDisplay = true;
      position = 1;
      mode = "compact";
      taskbarAlign = "center";
      widgetExpansion = "popout";
      iconSize = dockIconSize;
      spacing = dockSpacing;
      itemSpacing = dockSpacing;
      margin = 0;
      bottomGap = 0;
      inherit transparency;
      followInterfaceStyle = true;
      autoHide = false;
      smartAutoHide = true;
      useOverlayLayer = true;
      editOnRightClick = false;
      showOnFullscreen = true;
      openOnOverview = false;
      groupByApp = true;
      separatePinnedAndRunningApps = false;
      restoreSpecialWorkspaceOnClick = true;
      isolateDisplays = false;
      indicatorStyle = "circle";
      borderEnabled = false;
      borderColor = surface;
      borderOpacity = dockBorderOpacity;
      borderThickness = dockBorderThickness;
      launcherEnabled = true;
      launcherLogoMode = "os";
      launcherLogoCustomPath = "";
      launcherLogoColorOverride = "";
      launcherLogoSizeOffset = 0;
      launcherLogoBrightness = 0.5;
      launcherLogoContrast = 1;
      maxVisibleApps = 0;
      maxVisibleRunningApps = 0;
      showOverflowBadge = true;
      showTrash = true;
      trashFileManager = "default";
      trashCustomCommand = "";
      magnification = false;
      magnificationScale = dockMagnificationScale;
      magnificationProfile = "parabolic";
      magnificationExpand = false;
      order = [];
      widgets = [
        (dockWidget "dock_launcher" "dockLauncher")
        (dockWidget "dock_apps" "appsDock")
        (dockWidget "dock_trash" "dockTrash")
      ];
    };
    bottom = default // {position = 1;};
  in {configs = [bottom];};

  # ── Widget groups ──────────────────────────────────────────────────────────
  monitorWidgets = [
    (on "cpuUsage" {minimumWidth = true;})
    (on "cpuTemp" {minimumWidth = true;})
    (on "memUsage" {
      minimumWidth = true;
      showInGb = false;
    })
    (on "diskUsage" {
      mountPath = "/";
      diskUsageMode = 0;
      showMountPath = true;
      minimumWidth = true;
    })
    (simple "network_speed_monitor")
    (simple "nixMonitor")
  ];

  controlCenterButton = on "controlCenterButton" {
    showNetworkIcon = true;
    showBluetoothIcon = true;
    showAudioIcon = true;
    showAudioPercent = false;
    showVpnIcon = true;
    showBrightnessIcon = false;
    showBrightnessPercent = false;
    showMicIcon = false;
    showMicPercent = true;
    showBatteryIcon = false;
    showPrinterIcon = false;
    showScreenSharingIcon = true;
    showIdleInhibitorIcon = false;
    showDoNotDisturbIcon = false;
    controlCenterGroupOrder = [
      "network"
      "vpn"
      "bluetooth"
      "audio"
      "microphone"
      "brightness"
      "battery"
      "printer"
      "screenSharing"
      "idleInhibitor"
      "doNotDisturb"
    ];
  };

  systemTray = on "systemTray" {
    trayAutoOverflow = false;
    trayIconSpacing = 2;
    trayUseInlineExpansion = false;
    trayMaxVisibleItems = 0;
  };

  workspaceSwitcher = on "workspaceSwitcher" {
    showWorkspaceApps = true;
    maxWorkspaceIcons = 2;
    workspaceAppIconSizeOffset = 1;
    groupActiveWorkspaceApps = true;
    workspaceFollowFocus = true;
    showOccupiedWorkspacesOnly = true;
    reverseScrolling = true;
    workspaceColorMode = "primaryContainer";
    workspaceUnfocusedColorMode = "s"; # matches the live JSON; verify this is a valid mode
  };

  focusedWindow = on "focusedWindow" {
    focusedWindowCompactMode = false;
    focusedWindowSize = 1;
  };

  batteryDetailed = on "battery" {
    showBatteryPercent = true;
    showBatteryPercentOnlyOnBattery = true;
    showBatteryTime = false;
    showBatteryTimeOnlyOnBattery = false;
    batteryPillPercentSign = false;
  };

  # ── Control centre ─────────────────────────────────────────────────────────
  # Describe each row by widths only; col/row are computed.
  # Each row's widths should add up to controlColumns.
  controlRows = [
    [
      {
        id = "user";
        w = 4;
        small = false;
      }
      {
        id = "settings";
        w = 1;
      }
      {
        id = "power";
        w = 1;
      }
    ]
    [
      {
        id = "bluetooth";
        w = 3;
      }
      {
        id = "audioOutput";
        w = 3;
      }
    ]
    [
      {
        id = "wifi";
        w = 3;
      }
      {
        id = "audioInput";
        w = 3;
      }
    ]
    [
      {
        id = "darkMode";
        w = 1;
      }
      {
        id = "plugin_screenRecorder";
        w = 1;
      }
      {
        id = "plugin_dmsScreenshot";
        w = 1;
      }
      {
        id = "builtin_tailscale";
        w = 3;
      }
    ]
    [
      {
        id = "edit";
        w = 1;
      }
      {
        id = "idleInhibitor";
        w = 1;
      }
      {
        id = "doNotDisturb";
        w = 1;
      }
      {
        id = "plugin_dankKDEConnect";
        w = 3;
      }
    ]
  ];

  mkRow = row: items:
    (foldl' (acc: item: {
        col = acc.col + item.w;
        out =
          acc.out
          ++ [
            (tile (item
              // {
                inherit row;
                inherit (acc) col;
              }))
          ];
      }) {
        col = 0;
        out = [];
      }
      items)
    .out;

  controlTiles = concatLists (imap0 mkRow controlRows);
in {
  animation = {
    duration = 200;
    motion = 2;
  };
  applications = {
    substitutions = [
      {
        pattern = "zen-";
        replacement = "zen";
        type = "contains";
      }
    ];
  };
  avatar = {
    ring = accent;
  };
  bars = {
    inherit (bars) backups configs padding;
  };
  battery = {
    charge.limit = 90;
    notify = {
      charge.limit = true;
      low = true;
    };
    profile = "0";
    saver.auto = true;
  };
  blur = {
    border = {
      enable = false;
      seeded = true;
    };
    enable = true;
    foreground.layers = false;
  };
  buttons = {
    color.mode = accent;
  };
  calendar = {
    backend = "dankcal";
  };
  clipboard = {
    filter.remember = true;
    # `history` intentionally NOT set: it is runtime data (can contain copied
    # passwords/tokens) and anything evaluated into the Nix store is world-readable.
    paste = {
      click = true;
      enter = true;
    };
  };
  clock = {
    format = "24h";
    seconds = true;
    week.number = true;
  };
  config = {
    version = 42; # bump when DMS migrates its schema
  };
  controls = {
    columns = controlColumns;
    tiles.color.mode = accent;
    widgets = controlTiles;
  };
  corners = {
    radius = 0;
  };
  cursor = {
    theme = "material_dark_cursors";
    size = 24;
    niri = {
      hideWhenTyping = false;
      hideAfterInactiveMs = 0;
    };
    hyprland = {
      hideOnKeyPress = true;
      hideOnTouch = true;
      inactiveTimeout = 2;
    };
    dwl.cursorHideTimeout = 0;
  };
  displays = {
    preferred.wallpaper = screens;
    profile.auto = true;
  };
  dock = {
    inherit (docks) configs;
  };
  focus = {
    ring = {
      enable = false;
      width = 1.5;
    };
  };
  fonts = {
    mono.family = "Monospace";
    render = {
      quality = 4;
      type = 1;
    };
    sans.family = "Sans Serif";
  };
  frame = {
    bar = {
      padding = 2;
      size = 24;
    };
    enable = true;
    launcher = {
      arc.extend = true;
      edge.hover = true;
    };
    rounding = 0;
    thickness = 2;
  };
  greeter = {
    login.auto = true;
    pam.external = true;
  };
  hyprland = {
    glow = {
      enable = true;
      power = 3;
      range = 4;
    };
    groups.bar = {
      blur = true;
      hide.single = true;
      text.padding = 0;
    };
    layout = {
      border.size = -1;
      dwindle.split = {
        preserve = false;
        smart = true;
      };
      name = "dwindle";
    };
    resize.border = false;
    windows.opacity = 96;
  };
  icons = {
    theme = {
      adaptive = true;
      dark = "candy-icons";
      light = "Buuf";
    };
  };
  launcher = {
    border.enable = true;
    drawer.sections.apps = "tile";
    grid.columns = 3;
    include = {
      files = true;
      folders = true;
    };
    layer.overlay = true;
    spotlight.sections.apps = "tile";
    unload.close = true;
  };
  lock = {
    pam.external = true;
    suspend = true;
  };
  network = {
    preferred = "wifi";
  };
  notifications = {
    compact = true;
    fonts = {
      body.size = 10;
      summary.size = 12;
    };
    monitor.focused = true;
    overlay.enable = true;
    timeout.bar = true;
  };
  opacity = {
    floating = {
      background = floatingBackgroundOpacity;
      foreground = floatingForegroundOpacity;
      layers = true;
      sync = false;
    };
    foreground = 1;
    popup = popupOpacity;
  };
  osd = {
    media.enable = true;
    position = 6;
    power.profile.enable = true;
    value.always = true;
    workspace.enable = true;
  };
  plugins = {
    builtin = {
      dms_settings_search = mkTrigger "?";
      dms_clipboard_search = mkTrigger "cb";
      dms_power = mkTrigger "pw";
      dms_qr_generator = mkTrigger "qrg";
    };
  };
  power = {
    ac.lock.timeout = 1800;
    battery.suspend.timeout = 900;
    menu = {
      # "reboot"/"restart" and "poweroff"/"softreboot" overlap; kept to match the live config.
      actions = [
        "reboot"
        "logout"
        "poweroff"
        "lock"
        "suspend"
        "restart"
        "softreboot"
        "switchuser"
        "hibernate"
      ];
      grid = true;
    };
  };
  scrolling = {
    bars.enable = false;
  };
  sounds = {
    enable = false;
  };
  theme = {
    category = "dynamic";
    file = "/home/craole/.config/dms/themes/catppuccin.json";
    matugen = {
      contrast = -0.35;
      scheme = "scheme-smart";
      templates = {
        enable = true;
        foot = true;
        ghostty = true;
        gtk = true;
        vscode = true;
        zed = true;
        zen = true;
      };
    };
    name = "dynamic";
  };
  updates = {
    check.start = true;
  };
  wallpaper = {
    fill = "Fill";
  };
  widgets = {
    background.color = "sc";
    color.mode = "colorful";
  };
  windows = {
    centering = "geometric";
    floating.seeded = ["hyprland"];
  };
}

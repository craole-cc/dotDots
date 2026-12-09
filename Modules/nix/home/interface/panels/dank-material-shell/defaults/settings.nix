let
  # Tunables  change a value here and it propagates everywhere it is used.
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

  # Bar geometry
  barSpacing = 0;
  barInnerPadding = -8;
  barBottomGap = 0;
  barWidgetPadding = 8;
  gothRadius = 32;
  popupGap = 4;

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

  # Helpers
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
  trigger = trigger: {inherit trigger;};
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
    // (
      if small
      then {small = true;}
      else {}
    );

  # Bars
  bars = let
    # Bar geometry
    barSpacing = 0;
    barInnerPadding = -8;
    barBottomGap = 0;
    barWidgetPadding = 8;
    gothRadius = 32;
    popupGap = 4;

    # Bar border / outline
    barBorderOpacity = 0.25;
    barOutlineColor = accent;
    barOutlineOpacity = 1;

    # Bar behaviour
    autoHideDelay = 250;
    hoverPopoutDelay = 150;
    scrollX = "focusWindow";
    scrollY = "workspace";

    # Main bar specifics
    mainOutlineColor = surface;
    mainOutlineOpacity = 0.28;
    islandCornerRadius = 34;
    middleClick = "spotlight";

    defaults = {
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
      inherit maximiseWidgetIcons maximiseWidgetText fontScale iconScale;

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

      popupGapsAuto = true;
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
  in {
    top = {};
    right = {
      id = "bar1789057563774";

      autoHide = true;
      followInterfaceStyle = false;
      inherit hoverPopoutDelay;
      shadowDirectionMode = "inherit";
      shadowDirection = "top";
    };
    bottom = {
      id = "bar1789058160987";
    };
    left = {
      id = "bar1789058162218";

      autoHide = true;
      followInterfaceStyle = false;
      inherit hoverPopoutDelay;
      shadowDirectionMode = "inherit";
      shadowDirection = "top";
    };
    mkBar = id: name: overrides: defaults // {inherit id name;} // overrides;
    mkBarAlt = id: name: overrides:
      mkBar id name (secondaryDefaults // overrides);
  };
  bar2Id = "bar1789057563774";
  bar3Id = "bar1789058160987";
  bar4Id = "bar1789058162218";

  backupDefaults = {
    shadowIntensity = 0;
    squareCorners = true;
    attachToScreenEdge = false;
    gothCornersEnabled = false;
    borderEnabled = false;
  };

  # Shared by all four bars.
  barDefaults = {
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
    inherit maximiseWidgetIcons maximiseWidgetText fontScale iconScale;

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

    popupGapsAuto = true;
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

  # Extra defaults shared by bars 2-4.
  secondaryDefaults = {
    autoHide = true;
    followInterfaceStyle = false;
    inherit hoverPopoutDelay;
    shadowDirectionMode = "inherit";
    shadowDirection = "top";
  };

  mkBar = id: name: overrides: barDefaults // {inherit id name;} // overrides;
  mkSecondaryBar = id: name: overrides:
    mkBar id name (secondaryDefaults // overrides);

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
    workspaceUnfocusedColorMode = "s";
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

  # ── The bars themselves ────────────────────────────────────────────────────
  mainBar = mkBar "default" "Main Bar" {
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

  bar2 = mkSecondaryBar bar2Id "Bar 2" {
    enabled = false;
    position = 3;
    centerWidgets = [(simple "battery")] ++ monitorWidgets;
  };

  bar3 = mkSecondaryBar bar3Id "Bar 3" {
    inherit maximiseWidgetIcons maximiseWidgetText fontScale iconScale;
    enabled = false;
    position = 1;
    leftWidgets = [(simple "music")];
    rightWidgets = [
      (on "capsLockIndicator" {})
      (on "privacyIndicator" {})
      (on "notificationButton" {})
      (on "systemTray" {trayAutoOverflow = false;})
      (on "notepadButton" {})
      (off "wallpaperDiscovery")
      (simple "screenRecorder")
      (simple "clipboard")
      (simple "showDesktop")
    ];
  };

  bar4 = mkSecondaryBar bar4Id "Bar 4" {
    position = 2;
    autoHide = false;
    followInterfaceStyle = true;
    islandFloating = false;
    centerWidgets =
      [(on "clock" {}) (on "weather" {}) batteryDetailed]
      ++ monitorWidgets;
    rightWidgets = [
      # (off "wallpaperDiscovery" {})
      (simple "colorPicker")
      (on "developerUtilities" {})
      (on "notepadButton" {})
    ];
  };

  # Control centre
  controlTiles = [
    (tile {
      id = "user";
      col = 0;
      row = 0;
      w = 4;
      small = false;
    })
    (tile {
      id = "settings";
      col = 4;
      row = 0;
      w = 1;
    })
    (tile {
      id = "power";
      col = 5;
      row = 0;
      w = 1;
    })
    (tile {
      id = "bluetooth";
      col = 0;
      row = 1;
      w = 3;
    })
    (tile {
      id = "audioOutput";
      col = 3;
      row = 1;
      w = 3;
    })
    (tile {
      id = "wifi";
      col = 0;
      row = 2;
      w = 3;
    })
    (tile {
      id = "audioInput";
      col = 3;
      row = 2;
      w = 3;
    })
    (tile {
      id = "darkMode";
      col = 0;
      row = 3;
      w = 1;
    })
    (tile {
      id = "plugin_screenRecorder";
      col = 1;
      row = 3;
      w = 1;
    })
    (tile {
      id = "plugin_dmsScreenshot";
      col = 2;
      row = 3;
      w = 1;
    })
    (tile {
      id = "builtin_tailscale";
      col = 3;
      row = 3;
      w = 3;
    })
    (tile {
      id = "edit";
      col = 0;
      row = 4;
      w = 1;
    })
    (tile {
      id = "idleInhibitor";
      col = 1;
      row = 4;
      w = 1;
    })
    (tile {
      id = "doNotDisturb";
      col = 2;
      row = 4;
      w = 1;
    })
    (tile {
      id = "plugin_dankKDEConnect";
      col = 3;
      row = 4;
      w = 3;
    })
  ];

  # Dock
  dockMain = {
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
in {
  animation = {
    duration = 200;
    motion = 2;
  };
  applications.substitutions = [
    {
      pattern = "zen-";
      replacement = "zen";
      type = "contains";
    }
  ];
  avatar.ring = accent;
  bars = {
    backups = {
      default = backupDefaults;
      ${bar2Id} = backupDefaults;
      ${bar3Id} = backupDefaults;
      ${bar4Id} = backupDefaults;
    };
    configs = [mainBar bar2 bar3 bar4];
    padding = {
      shared = 0;
      sync = true;
    };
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
  buttons.color.mode = accent;
  clipboard = {
    filter.remember = true;
    history = import ./clipboard.nix;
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
  config.version = 42;
  controls = {
    columns = controlColumns;
    tiles.color.mode = accent;
    widgets = controlTiles;
  };
  corners.radius = 0;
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
  dock.configs = [dockMain];
  focus.ring = {
    enable = false;
    width = 1.5;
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
  icons.theme = {
    adaptive = true;
    dark = "System Default";
    light = "System Default";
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
  network.preferred = "wifi";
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
  plugins.builtin = {
    dms_settings_search = trigger "?";
    dms_clipboard_search = trigger "cb";
    dms_power = trigger "pw";
    dms_qr_generator = trigger "qrg";
  };
  power = {
    ac.lock.timeout = 1800;
    battery.suspend.timeout = 900;
    menu = {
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
  scrolling.bars.enable = false;
  sounds.enable = false;
  theme = {
    category = "dynamic";
    matugen = {
      contrast = -0.35;
      scheme = "scheme-smart";
      templates = {
        enable = true;
        foot = true;
        ghostty = true;
        gtk = true;
      };
    };
    name = "dynamic";
  };
  updates.check.start = true;
  wallpaper.fill = "Fill";
  widgets = {
    background.color = "sc";
    color.mode = "colorful";
  };
  windows = {
    centering = "geometric";
    floating.seeded = ["hyprland"];
  };
}

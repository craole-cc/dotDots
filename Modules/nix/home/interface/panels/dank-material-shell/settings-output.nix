{__}: let
  inherit (__.attrsets.construction) listToAttrs;
  inherit (__.attrsets.transformation) mapAttrsToList;
  inherit (__.lists.construction) concatLists;
  inherit (__.strings.construction) concatStringsSep;
  inherit (__.types.predicates) isAttrs isString;

  fields = {
    animation = {
      duration = "animationDuration";
      motion = "motionEffect";
      spring.bounce = "springBounce";
    };
    applications = {
      substitutions = "appIdSubstitutions";
    };
    audio.stream.devices.show = "audioShowStreamDevices";
    avatar = {
      ring = "avatarRing";
    };
    bars = {
      backups = "connectedFrameBarStyleBackups";
      configs = "barConfigs";
      padding = {
        shared = "barInsetPaddingShared";
        sync = "barInsetPaddingSyncAll";
      };
    };
    battery = {
      charge.limit = "batteryChargeLimit";
      notify = {
        charge.limit = "batteryNotifyChargeLimit";
        low = "batteryNotifyLow";
      };
      profile = "batteryProfileName";
      saver.auto = "batteryAutoPowerSaver";
    };
    blur = {
      border = {
        enable = "blurBorderEnabled";
        seeded = "blurBorderSeeded";
      };
      enable = "blurEnabled";
      foreground.layers = "blurForegroundLayers";
    };
    bluetooth.mpris.enable = "bluetoothMprisEnabled";
    buttons.color.mode = "buttonColorMode";
    calendar = {
      backend = "calendarBackend";
      task.default.id = "defaultTaskCalendarId";
    };
    clipboard = {
      filter.remember = "clipboardRememberTypeFilter";
      history = null;
      paste = {
        click = "clipboardClickToPaste";
        enter = "clipboardEnterToPaste";
      };
    };
    clock = {
      format = "clockFormat";
      seconds = "showSeconds";
      week.number = "showWeekNumber";
    };
    config.version = "configVersion";
    controls = {
      columns = "controlCenterColumns";
      tiles.color.mode = "controlCenterTileColorMode";
      widgets = "controlCenterWidgets";
    };
    corners.radius = "radiusStrength";
    cursor = "cursorSettings";
    dash = {
      options = "dashOptions";
      tab.position = "dashTabPosition";
      tabs = "dashTabs";
    };
    displays = {
      preferred = "screenPreferences";
      profile.auto = "displayProfileAutoSelect";
      snap.edge = "displaySnapToEdge";
    };
    dock.configs = "dockConfigs";
    focus = {
      ring = {
        enable = "focusRingEnabled";
        width = "focusRingWidth";
      };
    };
    fonts = {
      display.family = "displayFontFamily";
      mono.family = "monoFontFamily";
      render = {
        quality = "textRenderQuality";
        type = "textRenderType";
      };
      sans.family = "fontFamily";
      scale = "fontScale";
      weight = "fontWeight";
    };
    frame = {
      bar = {
        padding = "frameBarInsetPadding";
        size = "frameBarSize";
      };
      enable = "frameEnabled";
      launcher = {
        arc.extend = "frameLauncherArcExtender";
        edge.hover = "frameLauncherEdgeHover";
      };
      rounding = "frameRounding";
      thickness = "frameThickness";
    };
    greeter = {
      login.auto = "greeterAutoLogin";
      pam.external = "greeterPamExternallyManaged";
      widgets = "greeterWidgetInstances";
    };
    hyprland = {
      glow = {
        enable = "hyprlandGlowEnabled";
        power = "hyprlandGlowRenderPower";
        range = "hyprlandGlowRange";
      };
      groups.bar = {
        blur = "hyprlandGroupbarBlur";
        hide.single = "hyprlandGroupbarDisableWhenOnly";
        text.padding = "hyprlandGroupbarTextPadding";
      };
      layout = {
        border.size = "hyprlandLayoutBorderSize";
        dwindle.split = {
          preserve = "hyprlandDwindlePreserveSplit";
          smart = "hyprlandDwindleSmartSplit";
        };
        name = "hyprlandTilingLayout";
      };
      resize.border = "hyprlandResizeOnBorder";
      windows.opacity = "hyprlandWindowOpacity";
    };
    icons.theme = {
      adaptive = "iconThemePerMode";
      dark = "iconThemeDark";
      light = "iconThemeLight";
    };
    launcher = {
      border.enable = "dankLauncherV2BorderEnabled";
      drawer.sections = "appDrawerSectionViewModes";
      grid.columns = "appLauncherGridColumns";
      include = {
        files = "dankLauncherV2IncludeFilesInAll";
        folders = "dankLauncherV2IncludeFoldersInAll";
      };
      layer.overlay = "launcherUseOverlayLayer";
      size = "dankLauncherV2Size";
      spotlight.sections = "spotlightSectionViewModes";
      style = "launcherStyle";
      unload.close = "dankLauncherV2UnloadOnClose";
    };
    lock = {
      pam.external = "lockPamExternallyManaged";
      show.power.actions = "lockScreenShowPowerActions";
      suspend = "lockBeforeSuspend";
      widgets = "lockScreenWidgetInstances";
    };
    network.preferred = "networkPreference";
    notepad = {
      autosave = "notepadAutoSave";
      default.mode = "notepadDefaultMode";
      font.size = "notepadFontSize";
      line.numbers = "notepadShowLineNumbers";
      transparency = {
        override = "notepadTransparencyOverride";
        last.custom = "notepadLastCustomTransparency";
      };
      use.compositor.gap = "notepadUseCompositorGap";
    };
    notifications = {
      compact = "notificationCompactMode";
      fonts = {
        body.size = "notificationBodyFontSize";
        summary.size = "notificationSummaryFontSize";
      };
      monitor.focused = "notificationFocusedMonitor";
      overlay.enable = "notificationOverlayEnabled";
      popup.position = "notificationPopupPosition";
      timeout.bar = "notificationShowTimeoutBar";
    };
    opacity = {
      floating = {
        background = "floatingWindowTransparency";
        foreground = "floatingWindowForegroundTransparency";
        layers = "floatingWindowForegroundLayers";
        sync = "floatingWindowSyncGlobal";
      };
      foreground = "foregroundLayerTransparency";
      popup = "popupTransparency";
    };
    osd = {
      media.enable = "osdMediaPlaybackEnabled";
      position = "osdPosition";
      power.profile.enable = "osdPowerProfileEnabled";
      value.always = "osdAlwaysShowValue";
      workspace.enable = "osdWorkspaceEnabled";
    };
    plugins = {
      builtin = "builtInPluginSettings";
    };
    power = {
      ac.lock.timeout = "acLockTimeout";
      battery.suspend.timeout = "batterySuspendTimeout";
      menu = {
        actions = "powerMenuActions";
        grid = "powerMenuGridLayout";
      };
    };
    scrolling = {
      bars.enable = "scrollbarsEnabled";
      title.enable = "scrollTitleEnabled";
    };
    sounds = {
      enable = "soundsEnabled";
      system.theme = "useSystemSoundTheme";
    };
    theme = {
      category = "currentThemeCategory";
      file = "customThemeFile";
      matugen = {
        contrast = "matugenContrast";
        scheme = "matugenScheme";
        templates = {
          enable = "runDmsMatugenTemplates";
          foot = "matugenTemplateFoot";
          ghostty = "matugenTemplateGhostty";
          gtk = "matugenTemplateGtk";
          vscode = "matugenTemplateVscode";
          zed = "matugenTemplateZed";
          zen = "matugenTemplateZenBrowser";
        };
      };
      name = "currentThemeName";
    };
    updates.check.start = "updaterCheckOnStart";
    wallpaper.fill = "wallpaperFillMode";
    widgets = {
      background.color = "widgetBackgroundColor";
      color.mode = "widgetColorMode";
    };
    windows = {
      centering = "centeringMode";
      floating.seeded = "dmsWindowsFloatingSeeded";
    };
  };

  encode = path: fields: values:
    if !isAttrs values
    then throw "DMS settings.${concatStringsSep "." path} must be an attribute set."
    else
      concatLists (mapAttrsToList (name: value:
        if !(fields ? ${name})
        then throw "Unknown DMS setting: settings.${concatStringsSep "." (path ++ [name])}"
        else if fields.${name} == null
        then []
        else if isString fields.${name}
        then [
          {
            name = fields.${name};
            inherit value;
          }
        ]
        else encode (path ++ [name]) fields.${name} value)
      values);
in
  settings: {
    settings = listToAttrs (encode [] fields settings);
    clipboardSettings = settings.clipboard.history or {};
  }

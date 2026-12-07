{
  config,
  cfg,
  entryAfter,
  __,
  app,
  pkgs,
  ...
}: let
  inherit (__.attrsets.construction) optionalAttrs;
  inherit (__.filesystem.construction) concat;
  inherit (__.strings.transformation) escapeShellArg;
in
  optionalAttrs cfg.features.ui.dms {
    syncDmsVSCodeWallpaper = entryAfter ["reloadSystemd" "materialiseVSCodeProfile"] ''
      runtime_dir="''${XDG_RUNTIME_DIR:-/run/user/$(${pkgs.coreutils}/bin/id -u)}"
      if [ -S "$runtime_dir/bus" ]; then
        XDG_RUNTIME_DIR="$runtime_dir" DBUS_SESSION_BUS_ADDRESS="unix:path=$runtime_dir/bus" \
          ${pkgs.systemd}/bin/systemctl --user --no-block start dotdots-foot-dms-theme-reload.service \
          || echo "DMS appearance reload deferred until the user session is ready" >&2
      fi
    '';
    seedDmsVSCodeTheme = entryAfter ["linkGeneration"] ''
      source=${escapeShellArg (concat {
        root = config.programs.dank-material-shell.package.shellSource;
        stem = ["matugen" "vsix-build"];
      })}
      theme_version=$(${__.toolkit.binaries.jaq} -er '.version | strings | select(length > 0)' "$source/package.json")
      theme_dir="danklinux.dms-theme-$theme_version"

      seed_dms_theme() {
        root="$1"
        target="$root/$theme_dir"

        ${__.toolkit.binaries.mkdirp} "$root"

        for candidate in "$root"/danklinux.dms-theme-*; do
          [ -e "$candidate" ] || [ -L "$candidate" ] || continue
          [ "$candidate" = "$target" ] || ${__.toolkit.binaries.rmrf} "$candidate"
        done

        if [ -L "$target" ] || [ ! -f "$target/package.json" ]; then
          ${__.toolkit.binaries.rmrf} "$target"
          ${__.toolkit.binaries.cp} -RL "$source" "$target"
        fi
        ${__.toolkit.binaries.chmodRuw} "$target"
      }

      seed_dms_theme "${app.directories.extension}"
    '';
  }

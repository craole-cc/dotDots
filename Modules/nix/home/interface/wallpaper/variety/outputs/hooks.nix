# Build the backend hooks unless the user supplies custom executable paths.
{
  cfg,
  __,
  controller,
}: let
  inherit (__.strings.transformation) escapeShellArg;
  inherit (__.sources.access) getExe';
  inherit (__.toolkit.write) script;

  hook = action:
    if cfg.scripts.${action} != null
    then toString cfg.scripts.${action}
    else
      script "variety-${action}-wallpaper" ''
        exec ${getExe' controller "varietyctl"} ${escapeShellArg action} "$@"
      '';
in {
  setWallpaper = hook "set";
  getWallpaper = hook "get";
  setLockscreen = hook "set-lockscreen";
}

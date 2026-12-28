{
  config,
  user,
  host,
  __,
  ...
}: let
  inherit (__.modules.construction) mkConfig mkContext;
  inherit (__.options.construction) mkEnable;
  inherit (__.lists.predicates) isIn;

  context = mkContext {
    inherit config;
    dom = "shells";
    sub = "core";
    mod = "bash";
  };
  isAllowed = isIn "bash" ((user.shells or []) ++ (user.applications.allowed or []));
in
  mkConfig {
    inherit context;
    options.enable = mkEnable {
      inherit context;
      condition = isAllowed;
    };
    outputs = {
      home.sessionVariables.DOTS = host.home;
      programs.bash =
        (import ./settings.nix)
        // {
          enable = true;
          shellAliases = {
            cddots = ''cd -- "$DOTS"'';
            cdhome = ''cd -- "$HOME"'';
          };
        };
    };
  }

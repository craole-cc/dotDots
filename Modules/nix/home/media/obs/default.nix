{
  config,
  user,
  lib,
  __,
  host,
  pkgs,
  ...
}: let
  inherit (__.modules.construction) mkConfig mkContext;
  inherit (__.options.construction) mkEnable;
  inherit (__.lists.predicates) isIn;

  context = mkContext {
    inherit config;
    dom = "media";
    mod = "obs-studio";
  };
  isAllowed = isIn "video" (host.functionalities or []);
in
  mkConfig {
    inherit context;
    options.enable = mkEnable {
      inherit context;
      condition = isAllowed;
    };
    outputs.programs.obs-studio =
      {
        enable = true;
      }
      // import ./plugins.nix {
        inherit
          pkgs
          lib
          __
          user
          config
          ;
      };
  }

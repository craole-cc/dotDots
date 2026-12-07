{
  config,
  lib,
  __,
  user,
  pkgs,
  ...
}: let
  inherit (__.modules.construction) mkConfig mkContext;
  inherit (__.options.construction) mkEnable;
  inherit (lib.modules) mkMerge;
  inherit (__.applications.generators) userApplicationConfig;

  context = mkContext {
    inherit config;
    dom = "editor";
    mod = "helix";
    kind = "editor";
  };

  session = import ./session {
    inherit config __ pkgs;
    name = (__.applications.registry.resolve {value = "helix";}).launch.scratchpad;
  };

  resolved = userApplicationConfig {
    inherit context user pkgs;
    category = "tty";
    resolutionHints = [
      "hx"
      "helix"
      "helix-editor"
    ];
    requiresWayland = true;
    extraPackages = [session];
    extraProgramConfig = mkMerge [
      (import ./editor.nix)
      (import ./keybindings.nix {inherit pkgs __;})
      (import ./languages.nix)
      # (import ./themes.nix)
    ];
    debug = false;
  };
in
  mkConfig {
    inherit context;
    options.enable = mkEnable {
      inherit context;
      condition = resolved.enable;
    };
    outputs = {inherit (resolved) home programs;};
  }

{
  apps,
  config,
  __,
  pkgs,
  ...
}: let
  inherit (__.modules.construction) mkContext mkConfig;
  inherit (__.options.construction) mkEnable mkOption;
  inherit (__.strings.construction) toJSON;
  inherit (__.types.combinators) attrsOf;
  inherit (__.types.primitives) anything;

  context = mkContext {
    inherit config;
    dom = "version-control";
    sub = "tools";
    mod = "onefetch";
  };
  inherit (context) cfg;
in
  mkConfig {
    inherit context;
    options = {
      enable = mkEnable {
        inherit context;
        condition = apps.needs "onefetch" || apps.needs "fastfetch";
      };
      settings = mkOption {
        type = attrsOf anything;
        default = {};
        description = "Onefetch configuration options, using their long command-line names.";
      };
    };
    outputs = {
      home.packages = [pkgs.onefetch];
      xdg.configFile."onefetch/config.jsonc".text = toJSON cfg.settings;
    };
  }

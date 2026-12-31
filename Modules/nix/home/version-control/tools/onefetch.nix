{
  apps,
  config,
  __,
  pkgs,
  ...
}: let
  inherit (__.modules.construction) mkContext mkConfig;
  inherit (__.options.construction) mkEnable mkOption;
  inherit (__.types.primitives) strMatching;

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
      preset = mkOption {
        type = strMatching "[a-zA-Z0-9_-]+";
        default = "cowsay";
        description = "Name of a JSONC preset in Configuration/onefetch, without the file extension.";
      };
    };
    outputs = {
      home.packages = [pkgs.onefetch];
      xdg.configFile."onefetch/config.jsonc".source = ../../../../../Configuration/onefetch + "/${cfg.preset}.jsonc";
    };
  }

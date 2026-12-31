{
  apps,
  config,
  __,
  paths,
  pkgs,
  ...
}: let
  inherit (__.filesystem.predicates) pathExists;
  inherit (__.modules.construction) mkContext mkConfig mkIf;
  inherit (__.options.construction) mkEnable mkOption;
  inherit (__.filesystem.primitives) concat;
  inherit (__.types.primitives) strMatching;

  context = mkContext {
    inherit config;
    dom = "version-control";
    sub = "tools";
    mod = "onefetch";
  };
  inherit (context) cfg;

  presetPath = concat {
    root = paths.store.cfg.default;
    stem = ["onefetch" "${cfg.preset}.jsonc"];
  };
  presetSelected = cfg.preset != "";
  presetExists = presetSelected && pathExists presetPath;
in
  mkConfig {
    inherit context;
    options = {
      enable = mkEnable {
        inherit context;
        condition = apps.needs "onefetch" || apps.needs "fastfetch";
      };
      preset = mkOption {
        type = strMatching "[a-zA-Z0-9_-]*";
        default = "cowsay";
        description = "Name of a JSONC preset in Configuration/onefetch, without the file extension; empty disables preset installation.";
      };
    };
    outputs = {
      home.packages = [pkgs.onefetch];
      xdg.configFile = mkIf presetExists {
        "onefetch/config.jsonc".source = presetPath;
      };
      warnings = mkIf (presetSelected && !presetExists) [
        "Onefetch preset ${cfg.preset} was not found at ${presetPath}; no preset will be installed."
      ];
    };
  }

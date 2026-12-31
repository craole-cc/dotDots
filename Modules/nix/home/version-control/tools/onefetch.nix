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

  preset = rec {
    name = cfg.preset;
    path = {
      source = concat {
        root = paths.store.cfg.default;
        stem = ["onefetch" "${name}.jsonc"];
      };
      target = "onefetch/config.jsonc";
    };
    selected = name != "";
    exists = selected && pathExists path.source;
    configFile = mkIf exists {
      ${path.target}.source = path.source;
    };
    warnings = mkIf (selected && !exists) [
      "Onefetch preset ${name} was not found at ${path.source}; no preset will be installed."
    ];
  };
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
      xdg = {inherit (preset) configFile;};
      inherit (preset) warnings;
    };
  }

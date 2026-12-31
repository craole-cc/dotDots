{
  apps,
  config,
  __,
  paths,
  pkgs,
  ...
}: let
  inherit (__.attrsets.construction) optionalAttrs;
  inherit (__.attrsets.transformation) mapAttrs;
  inherit (__.filesystem.predicates) pathExists;
  inherit (__.lists.construction) optionals;
  inherit (__.modules.construction) mkContext mkConfig mkIf;
  inherit (__.options.construction) mkEnable mkOption;
  inherit (__.filesystem.primitives) concat;
  inherit (__.types.combinators) attrsOf nullOr;
  inherit (__.types.primitives) anything package strMatching;
  inherit (__.types.predicates) isNotEmpty;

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
    selected = isNotEmpty name;
    exists = selected && pathExists path.source;
    configFile = optionalAttrs exists {
      ${path.target}.source = path.source;
    };
    warnings = optionals (selected && !exists) [
      "Onefetch preset ${name} was not found at ${path.source}; no preset will be installed."
    ];
  };

  resolved = mapAttrs (_name: value: mkIf (isNotEmpty value) value) cfg.resolved;
in
  mkConfig {
    inherit context;
    options = {
      enable = mkEnable {
        inherit context;
        condition = apps.needs "onefetch" || apps.needs "fastfetch";
      };
      package = mkOption {
        type = package;
        default = pkgs.onefetch;
        description = "Onefetch package to install.";
      };
      resolved = mkOption {
        type = attrsOf anything;
        readOnly = true;
        default = {
          inherit (preset) configFile warnings;
        };
        description = "Resolved Onefetch preset configuration and warnings.";
      };
      preset = mkOption {
        type = nullOr (strMatching "[a-zA-Z0-9_-]*");
        default = "cowsay";
        description = "Name of a JSONC preset in Configuration/onefetch, without the file extension; null or empty disables preset installation.";
      };
    };
    outputs = {
      home.packages = [cfg.package];
      xdg = {inherit (resolved) configFile;};
      inherit (resolved) warnings;
    };
  }

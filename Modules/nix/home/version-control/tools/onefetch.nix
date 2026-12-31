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
  inherit (__.filesystem.predicates) isPathLike pathExists;
  inherit (__.lists.construction) optionals;
  inherit (__.modules.construction) mkContext mkConfig mkIf;
  inherit (__.options.construction) mkEnable mkOption;
  inherit (__.filesystem.primitives) concat;
  inherit (__.types.combinators) attrsOf nullOr oneOf;
  inherit (__.types.primitives) anything package path str;
  inherit (__.strings.predicates) hasPrefix;
  inherit (__.types.predicates) isPath;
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
    path = rec {
      root = concat {
        root = paths.store.cfg.default;
        stem = "onefetch";
      };
      candidate =
        if isPath name || hasPrefix "/" name
        then name
        else
          concat {
            inherit root;
            stem = name;
          };
      fallback = concat {
        inherit root;
        stem = "${name}.jsonc";
      };
      source =
        if selected && isPathLike name && pathExists candidate
        then candidate
        else if selected && (isPath name || hasPrefix "/" name)
        then candidate
        else fallback;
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
        default = {inherit (preset) configFile warnings;};
        description = "Resolved Onefetch preset configuration and warnings.";
      };
      preset = mkOption {
        type = nullOr (oneOf [path str]);
        default = "cowsay";
        description = "Path to a JSONC preset or its name in Configuration/onefetch; null or empty disables preset installation.";
      };
    };
    outputs = {
      home.packages = [cfg.package];
      xdg = {inherit (resolved) configFile;};
      inherit (resolved) warnings;
    };
  }

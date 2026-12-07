{
  config,
  __,
  ...
}: let
  context = mkContext {
    inherit config;
    dom = "interface";
    sub = "panels";
    mod = "quickshell";
  };
  inherit (context) cfg;
  inherit (__.modules.construction) mkConfig mkContext mkDefault;
  inherit (__.options.construction) mkOption;
  inherit (__.types.primitives) package;
  inherit (__.toolkit) packages;
in
  mkConfig {
    inherit context;
    options = {
      package = mkOption {
        description = "Package to use for QuickShell";
        default = packages.quickshell;
        type = package;
      };
    };

    outputs = {
      programs.quickshell = mkDefault {
        inherit (cfg) package;
      };
    };
  }

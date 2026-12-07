{
  config,
  host,
  __,
  ...
}: let
  context = mkContext {
    inherit config host;
    dom = "interface";
    sub = "environments";
    mod = "cosmic";
  };
  inherit (context) cfg ctx;

  inherit (__.modules.construction) mkConfig mkContext;
  inherit (__.options.construction) mkEnable;
in
  mkConfig {
    inherit context;
    options = {
      enable = mkEnable ({inherit context;} // ctx.wantsCosmic);
    };
    outputs = {
      services.desktopManager.cosmic = {
        inherit (cfg) enable;
        showExcludedPkgsWarning = false;
      };
    };
  }

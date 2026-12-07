{
  config,
  host,
  __,
  ...
}: let
  context = mkContext {
    inherit config host;
    dom = "interface";
    sub = "managers";
    mod = "niri";
  };
  inherit (context) cfg ctx;

  inherit (__.modules.construction) mkConfig mkContext;
  inherit (__.options.construction) mkEnable;
in
  mkConfig {
    inherit context;
    options = {
      enable = mkEnable ({inherit context;} // ctx.wantsNiri);
    };
    outputs = {
      programs.niri.enable = cfg.enable;
      services.iio-niri.enable = cfg.enable;
    };
  }

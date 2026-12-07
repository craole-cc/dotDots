{
  config,
  host,
  __,
  pkgs,
  ...
}: let
  context = mkContext {
    inherit config host;
    dom = "interface";
    sub = "environments";
    mod = "plasma";
  };
  inherit (context) cfg ctx;

  inherit (__.modules.construction) mkConfig mkContext;
  inherit (__.options.construction) mkEnable;
in
  mkConfig {
    inherit context;
    options = {
      enable = mkEnable ({inherit context;} // ctx.wantsPlasma);
    };
    outputs = {
      services.desktopManager.plasma6.enable = cfg.enable;
      environment.systemPackages = with pkgs.kdePackages; [
        plasma-browser-integration
        kde-gtk-config
        kdialog
      ];
    };
  }

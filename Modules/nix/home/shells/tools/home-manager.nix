{
  config,
  __,
  user,
  ...
}: let
  inherit (__.modules.construction) mkConfig mkContext;
  inherit (__.options.construction) mkEnable;

  context = mkContext {
    inherit config;
    dom = "shells";
    sub = "tools";
    mod = "home-manager";
  };
in
  mkConfig {
    inherit context;
    options.enable = mkEnable {
      inherit context;
      condition = user.applications.utilities.home-manager.enable or false;
    };
    outputs = {
      programs.home-manager.enable = true;
      news.display = "silent";
      manual.html.enable = true;
    };
  }

{
  config,
  __,
  user,
  ...
}: let
  inherit (config.programs) git;

  inherit (__.modules.construction) mkContext mkConfig;
  inherit (__.options.construction) mkEnable mkOption;
  inherit (__.types.combinators) nullOr;
  inherit (__.types.primitives) str;

  context = mkContext {
    inherit config;
    dom = "version-control";
    sub = "core";
    mod = "jujutsu";
  };
  inherit (context) cfg;
in
  mkConfig {
    inherit context;

    options = {
      enable = mkEnable {
        inherit context;
        condition = user.applications.utilities.jujutsu.enable or false;
      };

      user = {
        name = mkOption {
          type = nullOr str;
          default = git.settings.user.name or null;
          description = "Jujutsu user name";
        };
        email = mkOption {
          type = nullOr str;
          default = git.settings.user.email or null;
          description = "Jujutsu user email address";
        };
      };
    };

    outputs = {
      programs.jujutsu = {
        inherit (cfg) enable;
        settings.user = {
          name = cfg.user.name;
          email = cfg.user.email;
        };
      };
    };
  }

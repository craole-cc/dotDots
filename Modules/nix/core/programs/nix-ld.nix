{
  config,
  host,
  __,
  pkgs,
  ...
}: let
  context = mkContext {
    inherit config;
    dom = "programs";
    mod = "nix-ld";
  };
  inherit (context) cfg mod;

  inherit (__.modules.construction) mkConfig mkContext;
  inherit (__.options.construction) literalExpression mkEnable;
in
  mkConfig {
    inherit context;
    options = {
      enable = mkEnable {
        description = "nix-ld for prebuilt dynamically linked development tools";
        condition = host.capabilities.development;
        defaultText = literalExpression "host.capabilities.development";
      };
    };
    outputs = {
      programs.${mod}.enable = cfg.enable;
      environment.systemPackages = [pkgs.nix-ld];
    };
  }

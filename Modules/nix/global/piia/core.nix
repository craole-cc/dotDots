{
  lib,
  config,
  ...
}: let
  inherit (lib.modules) mkIf;
  inherit (lib.meta) hiPrio;
  cfg = config.programs.pi;
in {
  config = {
    environment.systemPackages = mkIf cfg.enable [
      cfg.package
      (hiPrio cfg.finalPackage)
    ];
  };
}

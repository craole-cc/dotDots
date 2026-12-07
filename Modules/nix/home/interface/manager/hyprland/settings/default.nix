{
  apps,
  host,
  __,
  keyboard,
  style,
  mkMerge,
  keys,
  withRules ? true,
  ...
}: let
  inherit (__.modules.construction) mkIf;
in {
  settings = mkMerge [
    (import ./core.nix {inherit apps keyboard;})
    (import ./io.nix {
      inherit apps host __;
      keyboard = keys;
    })
    (mkIf withRules (
      import ./rules {inherit apps keyboard __ style mkMerge;}
    ))
  ];
}

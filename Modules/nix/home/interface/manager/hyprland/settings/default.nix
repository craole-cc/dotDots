{
  apps,
  host,
  lix,
  keyboard,
  style,
  mkMerge,
  keys,
  withRules ? true,
  ...
}: let
  inherit (lix.modules.construction) mkIf;
in {
  settings = mkMerge [
    (import ./core.nix {inherit apps keyboard;})
    (import ./io.nix {
      inherit apps host lix;
      keyboard = keys;
    })
    (mkIf withRules (
      import ./rules {inherit apps keyboard lix style mkMerge;}
    ))
  ];
}

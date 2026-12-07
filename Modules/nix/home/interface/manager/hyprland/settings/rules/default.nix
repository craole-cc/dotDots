{
  __,
  keyboard,
  apps,
  style,
  mkMerge,
  ...
}: let
  workspaces = import ./workspaces.nix {inherit __ keyboard apps;};
  gaps = import ./gaps.nix {inherit (workspaces) specialWorkspaceNames;};
  window = import ./window.nix {inherit style;};
  layer = import ./layer.nix {inherit __;};
in
  mkMerge [
    layer
    workspaces
    gaps
    window
  ]

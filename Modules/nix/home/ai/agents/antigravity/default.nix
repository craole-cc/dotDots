{
  __,
  inputs,
  system,
  user,
  ...
}: let
  inherit (__.lists.construction) optional;
  inherit (__.lists.predicates) isIn;
  inherit (__.schema.packages) selectedPackages;

  selected = selectedPackages user;
  packages = inputs.antigravity.packages.${system};
in {
  home.packages =
    optional (isIn ["antigravity"] selected) packages.google-antigravity
    ++ optional (isIn ["antigravity-ide"] selected) packages.google-antigravity-ide;
}

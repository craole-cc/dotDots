{
  __,
  inputs,
  overlays,
  ...
}: let
  inherit (__.attrsets) listToAttrs;
in
  listToAttrs (
    map (name: {
      inherit name;
      value = import inputs.${name}.path;
    })
    overlays
  )

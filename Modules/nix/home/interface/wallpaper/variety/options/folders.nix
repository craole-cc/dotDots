{
  __,
  paths,
  ...
}: let
  inherit (__.attrsets.transformation) mapAttrs;
  inherit (__.options.construction) mkOption;
  inherit (__.types.primitives) str;
in {
  folders = mapAttrs (name: default:
    mkOption {
      type = str;
      inherit default;
      description = "Directory for ${name} wallpapers.";
    }) {
    inherit (paths.variety.wallpapers) downloaded fetched;
    preferred = paths.wallpapers.preferred;
  };
}

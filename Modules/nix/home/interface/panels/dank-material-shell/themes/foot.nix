{
  __,
  pkgs,
  user,
  configHome,
  ...
}: let
  inherit (__.filesystem.primitives) concat;
  inherit (__.strings.construction) concatStringsSep;
  inherit (__.styles.palettes) mkFootPalette;
  inherit (pkgs) writeText;
  inherit (user.theme) modes;
in {
  foot = let
    path = concat {
      root = configHome;
      stem = ["foot" "dotdots-colors.ini"];
    };
    tag = "foot-matugen-theme";
    file = "${tag}.toml";
    target = concat {
      root = configHome;
      stem = ["matugen" "dms" "configs" file];
    };
    source = writeText file ''
      [templates.${tag}]
      input_path = '${./foot.ini}'
      output_path = '${configHome}/foot/dank-colors.ini'
    '';
    fallback = writeText "foot-fallback-theme.ini" (
      concatStringsSep "\n" (map mkFootPalette (with modes; [dark light]))
    );
  in {
    configFile."${target}" = {inherit source;};
    matugenTemplateEnabled = true;
    inherit fallback path;
  };
}

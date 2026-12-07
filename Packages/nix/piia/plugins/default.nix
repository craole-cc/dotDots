# TODO: I'm pretty sure __.filesystem.* has better tooling for this
{__, ...} @ args: let
  inherit (__.attrsets.access) attrNames;
  inherit (__.attrsets.construction) listToAttrs nameValuePair;
  inherit (__.filesystem.access) readDir;
  inherit (__.lists.predicates) elem;
  inherit (__.lists.transformation) filter;
  inherit (__.strings.access) stringLength substring;
  inherit (__.strings.predicates) hasSuffix;

  lib = {
    mkPlugin = import ./${builder} args;
    inherit (__) fakeHash;
  };

  #> Files that live beside the plugins but are not plugins.
  builder = "builder.nix";
  support = ["default.nix" builder];

  entries = readDir ./.;
  files =
    filter
    (file:
      (entries.${file} == "regular")
      && (hasSuffix ".nix" file)
      && !(elem file support))
    (attrNames entries);
  stemOf = file: substring 0 (stringLength file - 4) file;
in {
  plugins = listToAttrs (
    map (file:
      nameValuePair (stemOf file)
      (import ./${file} (args // lib)))
    files
  );
}

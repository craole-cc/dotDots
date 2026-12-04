# TODO: I'm pretty sure lix.filesystem.* has better tooling for this
{lix, ...} @ args: let
  inherit (lix.attrsets.access) attrNames;
  inherit (lix.attrsets.construction) listToAttrs nameValuePair;
  inherit (lix.filesystem.access) readDir;
  inherit (lix.lists.predicates) elem;
  inherit (lix.lists.transformation) filter;
  inherit (lix.strings.access) stringLength substring;
  inherit (lix.strings.predicates) hasSuffix;

  lib = {
    mkPlugin = import ./${builder} args;
    inherit (lix) fakeHash;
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

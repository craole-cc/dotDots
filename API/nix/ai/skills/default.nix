{
  __,
  pkgs,
  inputs,
  ...
}: let
  inherit (__.attrsets.access) attrNames;
  inherit (__.attrsets.construction) listToAttrs;
  inherit (__.filesystem.access) readDir readFile;
  inherit (__.filesystem.primitives) concat;
  inherit (__.lists.transformation) filter;
  inherit (__.strings.access) stringLength substring;
  inherit (__.strings.predicates) hasSuffix;

  openai = let
    source =
      (inputs.codex-skills or {
        }).outPath or (pkgs.fetchFromGitHub {
        #? OpenAI's curated skills, pinned. To update:
        #? - bump `rev`,
        #? - set `hash` to lib.fakeHash
        #? - attempt build
        #? - copy the discovered hash Nix reports.
        owner = "openai";
        repo = "skills";
        rev = "49f948faa9258a0c61caceaf225e179651397431";
        hash = "sha256-t4oGnFg0YpxJaQiFpgTiwYhaFoZK6wPDiqvHoG0bXiU=";
      });
    target = name: let
      path = concat {
        root = source;
        stem = ["skills" ".curated" name];
      };
    in
      path;
  in {inherit source target;};

  #> Dynamically collect all custom `.md` skills in this directory.
  entries = readDir ./.;
  local = listToAttrs (
    map (file: {
      name = substring 0 (stringLength file - 3) file;
      value = readFile (./. + "/${file}");
    })
    (
      filter
      (file: entries.${file} == "regular" && hasSuffix ".md" file)
      (attrNames entries)
    )
  );
  hermesSource = null;
  provenance = null;
  documentation = null;
in {
  custom = local;
  curated = {
    default = ["gh-fix-ci" "gh-address-comments"];
    inherit (openai) source target;
  };
}

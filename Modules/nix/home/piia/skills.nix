{
  config,
  lix,
  paths,
  inputs,
  pkgs,
  ...
}: let
  inherit (lix.attrsets.access) attrNames;
  inherit (lix.attrsets.construction) listToAttrs nameValuePair;
  inherit (lix.filesystem.access) readDir;
  inherit (lix.filesystem.construction) mkPath;
  inherit (lix.filesystem.predicates) pathExists;
  inherit (lix.lists.transformation) filter;
  inherit (lix.strings.access) stringLength substring;
  inherit (lix.strings.predicates) hasSuffix;

  openai = let
    source =
      inputs.openaiSkills or (inputs.openai-skills or (
        throw "openaiSkills input missing"
      ));
  in
    lix.attrsets.construction.listToAttrs (map (
      name:
        lix.attrsets.construction.nameValuePair name
        (lix.filesystem.construction.mkPath source ["skills" ".curated" name])
    ) ["gh-fix-ci" "gh-address-comments"]);

  skillsDir = paths.skills or null;
  hasLocal = skillsDir != null && lix.filesystem.predicates.pathExists skillsDir;
  entries =
    if hasLocal
    then lix.filesystem.access.readDir skillsDir
    else {};
  localFiles =
    if hasLocal
    then
      lix.lists.transformation.filter
      (file: (entries.${file} == "regular") && (lix.strings.predicates.hasSuffix ".md" file))
      (lix.attrsets.access.attrNames entries)
    else [];
  stemOf = file: lix.strings.access.substring 0 (lix.strings.access.stringLength file - 3) file;
  local = lix.attrsets.construction.listToAttrs (
    map (
      file:
        lix.attrsets.construction.nameValuePair (stemOf file) (
          pkgs.runCommandLocal "skill-${stemOf file}" {} ''
            mkdir -p "$out"
            cp ${skillsDir + "/${file}"} "$out/SKILL.md"
          ''
        )
    )
    localFiles
  );
in {config = {programs.pi.skills = openai // local;};}

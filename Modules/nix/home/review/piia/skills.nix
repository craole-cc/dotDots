{
  config,
  __,
  paths,
  inputs,
  pkgs,
  ...
}: let
  inherit (__.attrsets.access) attrNames;
  inherit (__.attrsets.construction) listToAttrs nameValuePair;
  inherit (__.filesystem.access) readDir;
  inherit (__.filesystem.construction) mkPath;
  inherit (__.filesystem.predicates) pathExists;
  inherit (__.lists.transformation) filter;
  inherit (__.strings.access) stringLength substring;
  inherit (__.strings.predicates) hasSuffix;

  openai = let
    source =
      inputs.openaiSkills or (inputs.openai-skills or (
        throw "openaiSkills input missing"
      ));
  in
    __.attrsets.construction.listToAttrs (map (
      name:
        __.attrsets.construction.nameValuePair name
        (__.filesystem.construction.mkPath source ["skills" ".curated" name])
    ) ["gh-fix-ci" "gh-address-comments"]);

  skillsDir = paths.skills or null;
  hasLocal = skillsDir != null && __.filesystem.predicates.pathExists skillsDir;
  entries =
    if hasLocal
    then __.filesystem.access.readDir skillsDir
    else {};
  localFiles =
    if hasLocal
    then
      __.lists.transformation.filter
      (file: (entries.${file} == "regular") && (__.strings.predicates.hasSuffix ".md" file))
      (__.attrsets.access.attrNames entries)
    else [];
  stemOf = file: __.strings.access.substring 0 (__.strings.access.stringLength file - 3) file;
  local = __.attrsets.construction.listToAttrs (
    map (
      file:
        __.attrsets.construction.nameValuePair (stemOf file) (
          pkgs.runCommandLocal "skill-${stemOf file}" {} ''
            mkdir -p "$out"
            cp ${skillsDir + "/${file}"} "$out/SKILL.md"
          ''
        )
    )
    localFiles
  );
in {config = {programs.pi.skills = openai // local;};}

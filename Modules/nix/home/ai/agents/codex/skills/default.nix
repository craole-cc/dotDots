{
  __,
  pkgs,
  inputs,
  cfg,
  ...
}: let
  inherit (__.schema.construction) mkSchema;
  inherit (__.attrsets.construction) genAttrs;
  inherit (__.options.construction) mkOption;
  inherit (__.types.combinators) attrsOf either listOf;
  inherit (__.types.primitives) lines path str;
  shared = (mkSchema {}).ai.skills {inherit __ pkgs inputs;};
in {
  options = {
    curated.skills = mkOption {
      type = listOf str;
      default = shared.curated.default;
      description = "Skills selected from the shared pinned OpenAI curated source.";
    };
    skills = mkOption {
      type = attrsOf (either lines path);
      default = {};
      description = "Extra Codex skills overlaying the shared curated and custom skills.";
    };
  };
  program.skills = (genAttrs cfg.curated.skills shared.curated.target) // shared.custom // cfg.skills;
}

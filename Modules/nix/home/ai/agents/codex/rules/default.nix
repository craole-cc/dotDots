{
  __,
  cfg,
  ...
}: let
  inherit (__.schema.construction) mkSchema;
  shared = (mkSchema {}).ai.policy {inherit __;};
  inherit (__.options.construction) mkOption;
  inherit (__.types.combinators) attrsOf either;
  inherit (__.types.primitives) lines path;
in {
  options.rules = mkOption {
    type = attrsOf (either lines path);
    default.common = shared.codex;
    description = ''
      Command prefix rules, one file per name under `~/.codex/rules/`
      (`programs.codex.rules`). Add your own as extra names, such as
      `rules.work`, and they merge with the common set.
    '';
  };

  program = {inherit (cfg) rules;};
}

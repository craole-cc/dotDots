{
  __,
  inputs,
  system,
  user,
  ...
}: let
  inherit (__.lists.construction) optional;
  inherit (__.lists.predicates) isIn;
  inherit (__.schema.packages) selectedPackages;
in {
  home.packages = optional (isIn ["opencode"] (selectedPackages user)) inputs.llm-agents.packages.${system}.opencode;
}

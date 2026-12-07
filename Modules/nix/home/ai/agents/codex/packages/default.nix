{
  __,
  inputs,
  pkgs,
  ...
} @ args: let
  inherit (__.attrsets.aggregation) recursiveUpdate;
  inherit (__.lists.aggregation) foldl';
  inherit (__.sources.packages) pkgsFrom;

  tools = pkgsFrom {
    inherit inputs pkgs;
    sources = {
      codex = "llm-agents";
      chatgpt = "llm-agents";
    };
  };
in
  foldl' recursiveUpdate {} (
    map (file: import file (args // {inherit tools;})) [./cli ./app]
  )

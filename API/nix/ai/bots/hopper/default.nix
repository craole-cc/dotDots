{
  __,
  homePath,
  ...
}: let
  inherit (__.filesystem.access) readFile;
  role = (import ../../model-policy.nix).local;
in {
  bot.title = "Hopper";
  description = "Run small, local, free tasks on the llmhop model and name the jobs that need a cloud agent. Keep replies short and state what was not checked.";
  auth.file = "${homePath}/auth.json";
  home.file = {
    "SOUL.md" = readFile ./SOUL.md;
    "AGENTS.md" = readFile ./AGENTS.md;
  };
  settings = {
    model = {
      provider = role.provider;
      default = role.model;
    };
    agent.reasoning_effort = role.effort;
  };
  openbot = {
    enable = true;
    agentId = "agent-6a7339ba-60e5-49aa-8367-df8be5a6a964";
  };
}

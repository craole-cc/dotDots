{
  config,
  user,
  __,
  ...
}: let
  inherit (__.attrsets.construction) genAttrs nameValuePair;
  inherit (__.attrsets.transformation) mapAttrs';
  inherit (__.lists.aggregation) foldl';
  inherit (__.lists.predicates) isIn;
  inherit (__.modules.construction) mkConfig mkContext mkIf;
  inherit (__.options.construction) mkEnable mkOption;
  inherit (__.schema.packages) selectedPackages;
  inherit (__.strings.construction) toJSON optionalString;
  inherit (__.types.combinators) listOf;
  inherit (__.types.primitives) str;

  dom = "ai";
  sub = "agents";
  mod = "openbot";

  context = mkContext {inherit config dom sub mod;};
  inherit (context) cfg;

  homeDirectory = config.home.homeDirectory;
  botsRoot = ../../../../../../API/nix/ai/bots;

  declared = name:
    import (botsRoot + "/${name}") {
      inherit __;
      inherit homeDirectory;
      homePath = homeDirectory;
      environmentFiles = [];
      delegationProfiles = [];
    };

  declarations = genAttrs cfg.bots declared;

  # OpenBot has no declarative agent store: an agent exists in its database, and it
  # reads its workspace instructions from ~/OpenBot/Agents/<agent-id>/. So the bot
  # definition supplies the text, and `openbot.agentId` in that definition binds the
  # text to a created agent. Everything else is a reference copy for the owner.
  filesFor = name: let
    declaration = declarations.${name};
    files = declaration.home.file or {};
    binding = declaration.openbot or {};
    soul = files."SOUL.md" or "";
    agents = files."AGENTS.md" or "";
    workspace = {
      "SOUL.md" = soul;
      "AGENTS.md" = "${soul}${optionalString (soul != "" && agents != "") "\n\n"}${agents}";
      "agent.json" =
        toJSON {
          inherit name;
          title = declaration.bot.title or name;
          description = declaration.description or "";
          provider = declaration.settings.model.provider or null;
          model = declaration.settings.model.default or null;
          effort = declaration.settings.agent.reasoning_effort or null;
          inherit (binding) agentId;
        };
    };
    reference =
      mapAttrs' (file: text: nameValuePair "${config.xdg.configHome}/openbot/bots/${name}/${file}" {inherit text;})
      workspace;
    bound =
      if binding ? agentId
      then
        mapAttrs' (file: text: nameValuePair "${homeDirectory}/OpenBot/Agents/${binding.agentId}/${file}" {inherit text;}) {
          "SOUL.md" = workspace."SOUL.md";
          "AGENTS.md" = workspace."AGENTS.md";
        }
      else {};
  in
    reference // bound;
in
  mkConfig {
    inherit context;

    options = {
      enable = mkEnable {
        inherit context;
        condition = isIn ["openbot" "open-bot"] (selectedPackages user);
      };

      bots = mkOption {
        type = listOf str;
        default = ["hopper"];
        description = "Declared bots from API/nix/ai/bots whose SOUL.md and AGENTS.md are synced into OpenBot.";
      };
    };

    outputs = mkIf cfg.enable {
      home.file = foldl' (accumulator: name: accumulator // filesFor name) {} cfg.bots;
    };
  }

{
  flake,
  exportFixture ? false,
}: let
  inherit (flake.lib) lix;
  inherit (lix.lists.predicates) all any;
  inherit (lix.lists.selection) filter;
  inherit (lix.strings.predicates) hasInfix;

  pkgs = import flake.inputs.nixPackages {
    system = "x86_64-linux";
    config.allowUnfree = true;
  };
  toolkit = lix.tools.construction.mkToolkit {
    inherit pkgs;
    inputs = lix.sources.inputs.normalize {inherit (flake) inputs;};
  };
  toolkitAliases = lix.tools.construction.mkAliases {
    binaries.hermes = toolkit.records.hermes.paths.executable;
    aliases = lix.tools.construction.registry.sources.entries.hermes.aliases;
  };
  evaluateSchema = schema: toolkit: isolated: extra: let
    evaluated = flake.inputs.nixHomeManager.lib.homeManagerConfiguration {
      inherit pkgs;
      extraSpecialArgs = {
        inherit (flake) inputs;
        lix = lix // {inherit toolkit;};
        host = schema.host or {};
        user =
          {
            packages.ai-agent = ["hermes"];
            applications.allowed = ["hermes"];
          }
          // (schema.user or {});
      };
      modules = [
        flake.inputs.hermes.homeManagerModules.default
        ../../../Modules/nix/home/ai/agents/hermes
        ({
          config,
          options,
          ...
        }:
          removeAttrs (import ../../../Modules/nix/home/default.nix {
            inherit config options;
            lix = lix // {inherit toolkit;};
            top = "_";
          }) ["imports"])
        ({lib, ...}: {
          config = {
            _module.args.entryBetween = lib.hm.dag.entryBetween;
            home = {
              username = "hermes-test";
              homeDirectory = "/tmp/hermes-module-check";
              stateVersion = "26.05";
            };
            __.resolved.ai.agents.hermes-agent.defined = lib.mkMerge [
              (lib.mkIf isolated {
                profiles = lib.mkForce (extra.profiles or {});
                kanban = {
                  enable = extra.kanban.enable or false;
                  orchestrator = extra.kanban.orchestrator or null;
                  defaultAssignee = extra.kanban.defaultAssignee or null;
                  decomposition.model = lib.mkForce (extra.kanban.decomposition.model or {});
                };
              })
              (
                if isolated
                then removeAttrs extra ["profiles"]
                else extra
              )
            ];
          };
        })
      ];
    };
    declared = declarations:
      lix.attrsets.transformation.mapAttrs (_name: declaration:
        if (declaration._type or null) == "option"
        then declaration.default
        else declared declaration)
      declarations;
  in
    evaluated.config // {declaredHermesDefaults = declared evaluated.options.__.resolved.ai.agents.hermes-agent.defined;};
  evaluate = toolkit: isolated:
    evaluateSchema {
      user =
        if isolated
        then {}
        else {inherit ((lix.schema.construction.mkSchema {}).users.craole) ai;};
    }
    toolkit
    isolated;
  homeWith = toolkit: evaluate toolkit true;
  home = homeWith toolkit;
  production = evaluate toolkit false {};
  botFiles = schemaHome {
    host.ai.hermes.home.path = "/tmp/bot-home";
    user.ai.hermes = {
      lix,
      homeDirectory,
      homePath,
      ...
    }:
      import ../../../API/nix/ai/bots {
        inherit lix homeDirectory homePath;
        definitions = {
          receptionist = ../../../API/nix/ai/bots/receptionist;
          worker = ./fixtures/local-bot;
          disabled = throw "Disabled bot must not be loaded";
        };
        enabled = ["receptionist" "worker"];
      };
  };
  failures = evaluated: map (entry: entry.message) (filter (entry: !entry.assertion) evaluated.assertions);
  rejects = extra: let
    result = builtins.tryEval (builtins.deepSeq (home extra).assertions (failures (home extra) != []));
  in
    !result.success || result.value;
  baseline = home {};
  schemaHome = schema: evaluateSchema schema toolkit false {};
  hostPreferences.ai.hermes = {
    restart.seconds = 12;
    settings = {
      model = {
        provider = "custom";
        default = "host-model";
      };
      memory.memory_enabled = false;
    };
    gateway.enable = false;
    kanban.enable = false;
    auth.file = "/run/secrets/host.json";
    environment.files = ["/run/secrets/host.env"];
    profiles.worker = {
      description = "Host worker";
      bot.enable = true;
    };
  };
  hostConfigured = schemaHome {host = hostPreferences;};
  userConfigured = schemaHome {
    host = hostPreferences;
    user.ai.hermes = {
      restart.seconds = 8;
      settings.model.default = "user-model";
      profiles.worker.enable = false;
      auth.file = null;
      environment.files = [];
      kanban.profiles = [];
    };
  };
  emptyConfigured = schemaHome {
    host = hostPreferences;
    user.ai.hermes = {
      profiles = {};
      settings = {};
    };
  };
  alternatePackage = toolkit.packages.hermes.overrideAttrs (_previous: {pname = "hermes-toolkit-test";});
  customisedToolkit = toolkit // {packages = toolkit.packages // {hermes = alternatePackage;};};
  toolkitOverride = homeWith customisedToolkit {};
  serviceOverride = home {package = alternatePackage;};
  desktopPackage = toolkit.packages.hermes.hermesDesktop.overrideAttrs (_previous: {pname = "hermes-desktop-test";});
  desktopOverride = home {desktop.package = desktopPackage;};
  grouped = home {
    home = {
      path = "/tmp/grouped-hermes";
      file."SOUL.md" = "Main identity";
    };
    auth = {
      file = "/run/secrets/main-auth.json";
      overwrite = true;
    };
    extra = {
      args = ["--verbose"];
      packages = [pkgs.hello];
      plugins = [pkgs.hello];
      pythonPackages = [];
      dependencyGroups = ["messaging"];
    };
    environment = {
      variables.HERMES_TEST = "configured";
      files = ["/run/secrets/grouped.env"];
    };
    backend.extra.args = ["--no-browser"];
    restart = {
      when = "on-failure";
      seconds = 7;
    };
    profiles.worker = {
      home.file."SOUL.md" = "Worker identity";
      environment.variables.HERMES_WORKER = "configured";
      environment.files = ["/run/secrets/worker.env"];
      auth = {
        file = "/run/secrets/worker-auth.json";
        overwrite = true;
      };
      extra.plugins = [pkgs.hello];
    };
  };
  configuration = builtins.toFile "hermes-test.yaml" "model:\n  default: fixture-model\n";
  fileConfigured = home {config.file = configuration;};
  declaration = {
    gateway.enable = true;
    extra.dependencyGroups = ["messaging"];
    environment.files = ["/run/secrets/main.env"];
    settings.example.preserved = true;
    profiles = {
      intake = {
        description = "Collect requirements and route work.";
        bot = {
          enable = true;
          title = "Reception";
        };
        settings.model = {
          provider = "ollama";
          default = "qwen3:4b-instruct";
          base_url = "http://127.0.0.1:11434/v1";
        };
        environment.files = ["/run/secrets/intake.env"];
      };
      planner = {
        bot.enable = true;
        settings.model = {
          provider = "custom";
          default = "planner-model";
        };
      };
      reviewer = {
        settings.model = {
          provider = "custom";
          default = "review-model";
        };
      };
      parked.enable = false;
    };
    gateway.routes = [
      {
        platform = "telegram";
        profile = "intake";
        chat_id = "123";
      }
    ];
    kanban = {
      enable = true;
      profiles = ["planner" "reviewer"];
      orchestrator = "planner";
      defaultAssignee = "planner";
      decomposition = {
        enable = true;
        model = {
          provider = "custom";
          model = "planner-model";
        };
      };
    };
  };
  team = home declaration;
  activation = team.home.activation.hermesProfiles;
  settings = team.services.hermes-agent.settings;
  withChange = change: lix.attrsets.aggregation.recursiveUpdate declaration change;
in
  if exportFixture
  then {
    source = toolkit.records.hermes.paths.outPath;
    python = (toolkit.hermes.forConfig team.services.hermes-agent).package.hermesVenv.outPath;
    pythonDrv = (toolkit.hermes.forConfig team.services.hermes-agent).package.hermesVenv.drvPath;
    settings = team.services.hermes-agent.settings;
    defaultSettings =
      (home {
        profiles.worker = {};
        kanban.enable = true;
      }).services.hermes-agent.settings;
    profiles = lix.attrsets.transformation.mapAttrs (name: profile: {
      inherit (profile) settings;
      metadata = {
        ui_meta.hermes-bots =
          if profile.bot.enable
          then {inherit (profile.bot) title;}
          else null;
      };
    }) (lix.attrsets.transformation.filterAttrs (_name: profile: profile.enable) team.__.resolved.ai.agents.hermes-agent.defined.profiles);
  }
  else {
    profileNameRules =
      all lix.schema.hermes.isValidProfileName ["planner" "reviewer-2" "agent_1" "a" "0"]
      && all (name: !lix.schema.hermes.isValidProfileName name) ["" "default" "Default" "Planner" "-planner" "_planner" "with space" "with/slash" "é"];
    baselineDeclarations = baseline.declaredHermesDefaults == baseline.__.defaults.ai.agents.hermes-agent;
    independentDefaults =
      hostConfigured.__.defaults.ai.agents.hermes-agent
      == baseline.__.defaults.ai.agents.hermes-agent
      && userConfigured.__.defaults.ai.agents.hermes-agent == baseline.__.defaults.ai.agents.hermes-agent;
    hostPrecedence =
      hostConfigured.__.resolved.ai.agents.hermes-agent.defined.restart.seconds
      == 12
      && !hostConfigured.__.resolved.ai.agents.hermes-agent.defined.gateway.enable;
    userPrecedence =
      userConfigured.__.resolved.ai.agents.hermes-agent.defined.restart.seconds
      == 8
      && userConfigured.services.hermes-agent.settings.model.default == "user-model"
      && userConfigured.services.hermes-agent.settings.model.provider == "custom";
    schemaSiblings =
      !userConfigured.services.hermes-agent.settings.memory.memory_enabled
      && userConfigured.services.hermes-agent.settings.memory.user_profile_enabled
      && userConfigured.__.resolved.ai.agents.hermes-agent.defined.profiles.worker.description == "Host worker";
    schemaExplicitValues = let
      cfg = userConfigured.__.resolved.ai.agents.hermes-agent.defined;
    in
      !cfg.profiles.worker.enable && cfg.auth.file == null && cfg.environment.files == [] && cfg.kanban.profiles == [];
    schemaPackageOverrides = let
      configured = schemaHome {
        host.ai.hermes.package = alternatePackage;
        user.ai.hermes.desktop.package = desktopPackage;
      };
    in
      configured.services.hermes-agent.package
      == alternatePackage
      && configured.programs.hermes-agent.desktop.package == desktopPackage;
    schemaEmptySelections =
      emptyConfigured.__.resolved.ai.agents.hermes-agent.defined.profiles
      == {}
      && emptyConfigured.__.resolved.ai.agents.hermes-agent.defined.settings == {};
    featureComposition =
      team.__.resolved.ai.agents.hermes-agent.derived.home.activation ? hermesProfiles
      && any (package: package.name == "hermes-team-report") team.__.resolved.ai.agents.hermes-agent.derived.home.packages
      && team.__.resolved.ai.agents.hermes-agent.derived.services.hermes-agent.settings.kanban.dispatch_in_gateway
      && team.__.resolved.ai.agents.hermes-agent.derived.services.hermes-agent.settings.multiplex_profiles;
    botFiles =
      failures botFiles
      == []
      && botFiles.__.resolved.ai.agents.hermes-agent.defined.profiles.worker.settings.model.default == "local-skill-model"
      && !(botFiles.__.resolved.ai.agents.hermes-agent.defined.profiles ? hermes)
      && !(botFiles.__.resolved.ai.agents.hermes-agent.defined.profiles ? receptionist)
      && !(botFiles.__.resolved.ai.agents.hermes-agent.defined.profiles ? disabled)
      && botFiles.__.resolved.ai.agents.hermes-agent.defined.profiles.worker.bot.enable
      && hasInfix "You are the test worker." botFiles.__.resolved.ai.agents.hermes-agent.defined.profiles.worker.home.file."SOUL.md"
      && hasInfix "/profiles/worker/skills/example/SKILL.md" botFiles.home.activation.hermesProfiles.data;
    hostHomeOverride = let
      configured = schemaHome {
        host.ai.hermes.home.path = "/tmp/host-hermes";
        user.ai.hermes = (lix.schema.construction.mkSchema {}).users.craole.ai.hermes;
      };
    in
      configured.services.hermes-agent.hermesHome
      == "/tmp/host-hermes"
      && configured.services.hermes-agent.workingDirectory == "/tmp/host-hermes"
      && configured.home.sessionVariables.HERMES_HOME == "/tmp/host-hermes";
    userHomeOverride = let
      configured = schemaHome {
        host.ai.hermes.home.path = "/tmp/host-hermes";
        user.ai.hermes.home.path = "/tmp/user-hermes";
      };
    in
      configured.services.hermes-agent.hermesHome
      == "/tmp/user-hermes"
      && configured.services.hermes-agent.workingDirectory == "/tmp/user-hermes";
    hostProjectsOverride = let
      configured = schemaHome {host.paths.stems.home.projects = ["Work"];};
    in
      configured.services.hermes-agent.hermesHome == "${configured.home.homeDirectory}/Work/hermes";
    userProjectsOverride = let
      configured = schemaHome {
        host.paths.stems.home.projects = ["HostWork"];
        user.paths.stems.home.projects = ["UserWork"];
      };
    in
      configured.services.hermes-agent.hermesHome == "${configured.home.homeDirectory}/UserWork/hermes";
    enrichedProjectsOverride = let
      configured = schemaHome {user.paths.home.projects.stem = ["ResolvedWork"];};
    in
      configured.services.hermes-agent.hermesHome == "${configured.home.homeDirectory}/ResolvedWork/hermes";
    botLocalSkillAssets =
      botFiles.__.resolved.ai.agents.hermes-agent.defined.profiles.worker.home.file ? "skills/example/SKILL.md"
      && botFiles.__.resolved.ai.agents.hermes-agent.defined.profiles.worker.home.file ? "skills/example/references/evidence.md"
      && botFiles.__.resolved.ai.agents.hermes-agent.defined.profiles.worker.home.file."skills/example/references/evidence.md" == "Explicit bot override"
      && botFiles.__.resolved.ai.agents.hermes-agent.defined.profiles.worker.home.file."home-path.txt" == "/tmp/bot-home"
      && !(botFiles.services.hermes-agent.hermesHomeFiles ? "skills/example/SKILL.md");
    freshHome =
      production.services.hermes-agent.hermesHome
      == "${production.home.homeDirectory}/Projects/hermes"
      && production.home.sessionVariables.HERMES_HOME == production.services.hermes-agent.hermesHome
      && production.services.hermes-agent.workingDirectory == production.services.hermes-agent.hermesHome;
    sharedSkills =
      hasInfix "# Plan first" production.services.hermes-agent.hermesHomeFiles."skills/plan-first/SKILL.md"
      && hasInfix "# Nix style" production.services.hermes-agent.hermesHomeFiles."skills/nix-style/SKILL.md"
      && production.services.hermes-agent.hermesHomeFiles ? "skills/gh-address-comments/SKILL.md"
      && production.services.hermes-agent.hermesHomeFiles ? "skills/gh-fix-ci/SKILL.md";
    sharedOverrides = let
      configured = schemaHome {
        user.ai.hermes = {
          shared.skills = {
            enable = true;
            curated = [];
          };
          shared.rules.enable = true;
          home.file = {
            "skills/nix-style/SKILL.md" = "User skill";
            "AGENTS.md" = "User policy";
          };
          settings.command_allowlist = ["custom command"];
        };
      };
    in
      configured.services.hermes-agent.hermesHomeFiles."skills/nix-style/SKILL.md"
      == "User skill"
      && configured.services.hermes-agent.hermesHomeFiles."AGENTS.md" == "User policy"
      && configured.services.hermes-agent.settings.command_allowlist == ["custom command"];
    offlineDocumentation = let
      files = production.services.hermes-agent.hermesHomeFiles;
    in
      hasInfix "# Hermes Agent Documentation" (lix.filesystem.access.readFile files."skills/hermes-agent-docs/SKILL.md")
      && hasInfix "# Kanban"
      (lix.filesystem.access.readFile files."skills/hermes-agent-docs/references/upstream/user-guide/features/kanban.md")
      && hasInfix "MIT License" (lix.filesystem.access.readFile files."skills/hermes-agent-docs/references/UPSTREAM-LICENSE")
      && hasInfix "https://github.com/NousResearch/hermes-agent"
      (lix.filesystem.access.readFile files."skills/hermes-agent-docs/references/SOURCE.json");
    curatedSkillContents = let
      files = production.services.hermes-agent.hermesHomeFiles;
    in
      hasInfix "name: gh-address-comments" (lix.filesystem.access.readFile files."skills/gh-address-comments/SKILL.md")
      && hasInfix ''name: "gh-fix-ci"'' (lix.filesystem.access.readFile files."skills/gh-fix-ci/SKILL.md");
    binarySkillAssets = let
      asset = production.services.hermes-agent.hermesHomeFiles."skills/gh-address-comments/assets/github.png";
    in
      lix.types.predicates.isPath asset
      && lix.filesystem.predicates.pathExists asset;
    sharedRules =
      lix.lists.predicates.elem "git push *" production.services.hermes-agent.settings.command_allowlist
      && !(lix.lists.predicates.elem "git reset --hard *" production.services.hermes-agent.settings.command_allowlist)
      && hasInfix "Ask for approval before running `git reset --hard`" production.services.hermes-agent.hermesHomeFiles."AGENTS.md";
    botLocalInstructions =
      hasInfix "Receptionist is an alias" production.services.hermes-agent.hermesHomeFiles."AGENTS.md"
      && !(hasInfix "# Local Team Operating Policy" production.services.hermes-agent.hermesHomeFiles."SOUL.md")
      && hasInfix "# Developer Operations" production.__.resolved.ai.agents.hermes-agent.defined.profiles.developer.home.file."AGENTS.md"
      && hasInfix "# Local Team Operating Policy" production.__.resolved.ai.agents.hermes-agent.defined.profiles.developer.home.file."AGENTS.md";
    rootIdentity =
      hasInfix "You are Hermes, the gateway" production.services.hermes-agent.hermesHomeFiles."SOUL.md"
      && !(production.services.hermes-agent.settings.model ? base_url)
      && production.services.hermes-agent.authFile == null
      && lix.lists.predicates.elem "${production.services.hermes-agent.hermesHome}/credentials.env" production.services.hermes-agent.environmentFiles;
    productionRoster =
      failures production
      == []
      && lix.attrsets.access.attrNames production.__.resolved.ai.agents.hermes-agent.defined.profiles
      == ["anthropologist" "architect" "assistant" "auditor" "coordinator" "developer" "intern" "librarian" "scribe"]
      && production.__.resolved.ai.agents.hermes-agent.defined.kanban.enable
      && production.__.resolved.ai.agents.hermes-agent.defined.gateway.multiplex;
    sharedCredentials = let
      cfg = production.__.resolved.ai.agents.hermes-agent.defined;
      destination = "${cfg.home.path}/credentials.env";
      private = "${production.home.homeDirectory}/Private";
    in
      cfg.credentials.sources
      == ["${private}/hermes.env" "${private}/hermes/.env" "${private}/hermes/*.env"]
      && cfg.gateway.telegram.source == "${private}/hermes/.env"
      && all (profile: lix.lists.predicates.elem destination profile.environment.files) (lix.attrsets.access.attrValues cfg.profiles)
      && lix.lists.predicates.elem destination production.services.hermes-agent.environmentFiles
      && lix.lists.predicates.elem "hermesProfiles" production.home.activation.hermesCredentials.before
      && lix.lists.predicates.elem "hermesAgentSetup" production.home.activation.hermesCredentials.before;
    coordinatorDelegation = let
      cfg = production.__.resolved.ai.agents.hermes-agent.defined;
      coordinator = cfg.profiles.coordinator;
    in
      coordinator.extra.plugins
      == []
      && coordinator.settings.plugins.enabled == []
      && lix.lists.predicates.elem "advanced-delegation" coordinator.settings.plugins.disabled
      && coordinator.settings.agent.disabled_toolsets == ["delegation"]
      && all (platform:
        coordinator.settings.platform_toolsets.${platform} == ["repository_read" "skills" "kanban" "terminal"])
      ["cli" "telegram" "api_server"]
      && coordinator.settings.agent.max_turns == 12;
    sharedCcki = let
      cfg = production.__.resolved.ai.agents.hermes-agent.defined;
    in
      cfg.knowledge.enable
      && cfg.knowledge.root == "${production.home.homeDirectory}/Projects/craole-cc/ccki"
      && production.services.hermes-agent.environment.CCKI == cfg.knowledge.root
      && production.services.hermes-agent.environment.CCKI_COMMAND == "ccki"
      && production.home.sessionVariables.CCKI == cfg.knowledge.root;
    scheduledProfiles = let
      profiles = production.__.resolved.ai.agents.hermes-agent.defined.profiles;
      scheduled = lix.attrsets.transformation.filterAttrs (_name: profile: profile.settings.scheduled_routes.enabled or false) profiles;
    in
      lix.attrsets.access.attrNames scheduled
      == ["architect" "developer" "intern" "scribe"]
      && production.services.hermes-agent.settings.agent.reasoning_effort == "medium"
      && profiles.developer.settings.model.default == "gpt-6.1-terra"
      && profiles.developer.settings.agent.reasoning_effort == "medium"
      && profiles.scribe.settings.model.default == "gpt-6.1-terra"
      && profiles.scribe.settings.agent.reasoning_effort == "medium"
      && profiles.intern.settings.agent.reasoning_effort == "high"
      && hasInfix "gpt-6.1-terra" profiles.scribe.home.file."routing-policy.json"
      && profiles.scribe.settings.agent.reasoning_overrides."deepseek-flash" == "low"
      && profiles.developer.settings.agent.reasoning_overrides."deepseek-flash" == "medium"
      && all (name:
        profiles.${name}.settings.scheduled_routes.policy_file
        == "${production.services.hermes-agent.hermesHome}/profiles/${name}/routing-policy.json"
        && profiles.${name}.environment.files == ["${production.services.hermes-agent.hermesHome}/credentials.env"]
        && hasInfix "deepseek" profiles.${name}.home.file."routing-policy.json") (lix.attrsets.access.attrNames scheduled);
    routineQuotaRoutes = let
      cfg = production.__.resolved.ai.agents.hermes-agent.defined;
      routes =
        [production.services.hermes-agent.settings]
        ++ map (name: cfg.profiles.${name}.settings) ["coordinator"];
    in
      all (settings:
        settings.model.provider
        == "deepseek"
        && settings.model.default == "deepseek-flash"
        && !settings.scheduled_routes.enabled
        && settings.fallback_providers == []
        && settings.fallback_model == null
        && all (task:
          task.provider
          == "deepseek"
          && task.model == "deepseek-flash"
          && task.fallback_chain == []) (lix.attrsets.access.attrValues settings.auxiliary))
      routes
      && all (name: cfg.profiles.${name}.terse.level == "lite") ["coordinator" "intern" "scribe"]
      && hasInfix "Be concise. No filler" cfg.home.file."SOUL.md"
      && cfg.profiles.auditor.settings.model.provider == "openai-codex";
    boundedDispatch = let
      cfg = production.__.resolved.ai.agents.hermes-agent.defined;
      settings = production.services.hermes-agent.settings;
    in
      cfg.kanban.enable
      && settings.kanban.dispatch_in_gateway
      && settings.kanban.dispatch_profiles
      == [
        "coordinator"
        "developer"
        "architect"
        "scribe"
        "intern"
        "auditor"
      ]
      && settings.kanban.orchestrator_profile == "coordinator"
      && settings.kanban.default_assignee == "developer"
      && !settings.kanban.auto_decompose
      && settings.kanban.execution_limits.enabled
      && settings.kanban.execution_limits.require_independent_review
      && settings.kanban.execution_limits.max_runs == 8
      && settings.kanban.execution_limits.max_correction_rounds == 2
      && settings.kanban.failure_limit == 2
      && settings.kanban.max_in_progress == 1
      && settings.kanban.max_in_progress_per_profile == 1
      && settings.kanban.auto_subscribe_on_create
      && settings.kanban.completion_delivery_mode == "notify"
      && settings.kanban.notify_in_gateway
      && all
      (
        name:
          cfg.profiles.${name}.settings.fallback_providers
          != []
          && hasInfix "fallback-policy.json"
          (lix.lists.access.head cfg.profiles.${name}.settings.fallback_providers).off_peak_policy_file
      )
      [
        "developer"
        "architect"
        "auditor"
        "intern"
        "scribe"
      ]
      && cfg.profiles.architect.settings.platform_toolsets.cli
      == [
        "repository_read"
        "skills"
        "kanban"
      ]
      && cfg.profiles.auditor.settings.agent.max_turns == 30
      && lix.lists.predicates.elem "sdlc-review" cfg.profiles.auditor.settings.skills.allowed;
    portedProfileContracts = let
      profiles = production.__.resolved.ai.agents.hermes-agent.defined.profiles;
    in
      all (name:
        profiles.${name}.bot.enable
        && profiles.${name}.auth.file == "${production.services.hermes-agent.hermesHome}/auth.json"
        && !profiles.${name}.auth.overwrite
        && profiles.${name}.settings.skills.external_dirs == ["${production.services.hermes-agent.hermesHome}/skills"]
        && !(profiles.${name}.settings.model ? base_url)
        && profiles.${name}.home.file ? "AGENTS.md") (lix.attrsets.access.attrNames profiles)
      && profiles.architect.settings.model.default == "gpt-6.2-sol"
      && profiles.intern.settings.model.default == "gpt-6-luna"
      && lix.lists.predicates.elem "terminal" profiles.architect.settings.agent.disabled_toolsets
      && hasInfix "Durable Work And Native Kanban" profiles.coordinator.home.file."AGENTS.md"
      && hasInfix "/profiles/coordinator/config.yaml" production.home.activation.hermesProfiles.data;
    partialRosterOverride = let
      configured = evaluate toolkit false {profiles.planner.settings.memory.memory_enabled = false;};
      profiles = configured.__.resolved.ai.agents.hermes-agent.defined.profiles;
    in
      !(profiles ? researcher)
      && !profiles.planner.settings.memory.memory_enabled;
    normalizedBaseline = !(baseline.__.updates.ai.agents.hermes-agent or {} ? profiles);
    resolvedOutputs =
      production.__.resolved.ai.agents.hermes-agent.derived.services.hermes-agent.hermesHome
      == production.services.hermes-agent.hermesHome;
    aggregateOutputs = production.__.outputs.programs.hermes-agent.enable == production.programs.hermes-agent.enable;
    computedUpdates =
      production.__.updates.ai.agents.hermes-agent.enable
      && production.__.updates.ai.agents.hermes-agent.home.path == "${production.home.homeDirectory}/Projects/hermes";
    explicitUpdates =
      (home {
        gateway.multiplex = false;
        restart.seconds = 9;
      }).__.updates.ai.agents.hermes-agent.restart.seconds
      == 9;
    disabledOutputs = (home {enable = false;}).__.resolved.ai.agents.hermes-agent.derived == {};
    flatOptions =
      !(baseline.__.resolved.ai.agents.hermes-agent.defined ? services)
      && baseline.__.resolved.ai.agents.hermes-agent.defined.package == toolkit.packages.hermes;
    flatGateway = baseline.__.resolved.ai.agents.hermes-agent.defined.gateway.enable;
    groupedHome =
      grouped.services.hermes-agent.hermesHome
      == "/tmp/grouped-hermes"
      && grouped.services.hermes-agent.hermesHomeFiles."SOUL.md" == "Main identity";
    groupedAuth =
      grouped.services.hermes-agent.authFile
      == "/run/secrets/main-auth.json"
      && grouped.services.hermes-agent.authFileForceOverwrite;
    groupedExtra =
      grouped.services.hermes-agent.extraArgs
      == ["--verbose"]
      && grouped.services.hermes-agent.extraPackages == [pkgs.hello pkgs.systemd]
      && grouped.services.hermes-agent.extraPlugins == [pkgs.hello]
      && grouped.services.hermes-agent.extraPythonPackages == []
      && grouped.services.hermes-agent.extraDependencyGroups == ["messaging"];
    groupedEnvironment =
      grouped.services.hermes-agent.environment.HERMES_TEST
      == "configured"
      && grouped.services.hermes-agent.environmentFiles == ["/run/secrets/grouped.env"];
    groupedConfig =
      fileConfigured.services.hermes-agent.configFile
      == configuration
      && baseline.__.resolved.ai.agents.hermes-agent.defined.config.file == null;
    profileEnvironment =
      hasInfix "/run/secrets/worker.env" grouped.home.activation.hermesProfiles.data
      && !(grouped.__.resolved.ai.agents.hermes-agent.defined.profiles.worker ? environmentFiles);
    groupedBackend = grouped.services.hermes-agent.backend.extraArgs == ["--no-browser"];
    restartDefaults =
      baseline.__.resolved.ai.agents.hermes-agent.defined.restart
      == {
        when = "always";
        seconds = 5;
      };
    groupedRestart =
      grouped.services.hermes-agent.restart
      == "on-failure"
      && grouped.services.hermes-agent.restartSec == 7;
    groupedProfile =
      hasInfix "/tmp/grouped-hermes/profiles/worker/SOUL.md" grouped.home.activation.hermesProfiles.data
      && hasInfix "/run/secrets/worker-auth.json" grouped.home.activation.hermesProfiles.data
      && failures grouped == [];
    groupedNames = let
      cfg = grouped.__.resolved.ai.agents.hermes-agent.defined;
    in
      !(cfg ? hermesHome)
      && !(cfg ? hermesHomeFiles)
      && !(cfg ? authFile)
      && !(cfg ? authFileForceOverwrite)
      && !(cfg ? extraArgs)
      && !(cfg ? extraDependencyGroups)
      && !(cfg ? extraPackages)
      && !(cfg ? extraPlugins)
      && !(cfg ? extraPythonPackages)
      && !(cfg ? environmentFiles)
      && !(cfg ? configFile)
      && !(cfg ? restartSec)
      && !(cfg.backend ? extraArgs)
      && !(cfg.profiles.worker ? hermesHomeFiles)
      && !(cfg.profiles.worker ? authFile)
      && !(cfg.profiles.worker ? extraPlugins);
    toolkitPackage = baseline.services.hermes-agent.package == toolkit.packages.hermes;
    toolkitSource = toolkit.records.hermes.paths.outPath == flake.inputs.hermes.outPath;
    toolkitExecutable =
      lix.tools.construction.registry.sources.entries.hermes.exe
      == "hermes"
      && toolkit.records.hermes.command == "hermes";
    toolkitAlias = hasInfix "/bin/hermes --tui" toolkitAliases.hermes-tui;
    preparedToolkitPackage =
      toolkit.packages.hermes.hermesVenv != flake.inputs.hermes.packages.x86_64-linux.default.hermesVenv;
    profileAlias = toolkitAliases.hermesProfile == "${toolkit.packages.hermes}/bin/hermes --profile";
    profilesAlias = toolkitAliases.hermesProfiles == "${toolkit.packages.hermes}/bin/hermes profile";
    configuredAliases = let
      runtime = toolkit.hermes.forConfig serviceOverride.services.hermes-agent;
    in
      runtime.package
      == serviceOverride.programs.hermes-agent.package
      && runtime.binaries.hermesProfile == "${runtime.package}/bin/hermes --profile";
    cliDependencies = baseline.programs.hermes-agent.package == toolkit.hermes.effectivePackage baseline.services.hermes-agent;
    toolkitOverride = toolkitOverride.services.hermes-agent.package == alternatePackage;
    serviceOverride =
      serviceOverride.services.hermes-agent.package
      == alternatePackage
      && serviceOverride.programs.hermes-agent.package == toolkit.hermes.effectivePackage serviceOverride.services.hermes-agent;
    desktopOverride = desktopOverride.programs.hermes-agent.desktop.package == desktopPackage;
    unifiedPrograms = let
      cfg = baseline.__.resolved.ai.agents.hermes-agent.defined;
    in
      !(cfg ? programs)
      && !(baseline.__.defaults.ai.agents.hermes-agent ? programs)
      && cfg.enable == baseline.programs.hermes-agent.enable;
    defaults =
      !baseline.__.defaults.ai.agents.hermes-agent.enable
      && baseline.__.defaults.ai.agents.hermes-agent.package == toolkit.packages.hermes;
    disabled = let
      configured = home {enable = false;};
    in
      !configured.services.hermes-agent.enable
      && !configured.programs.hermes-agent.enable
      && !configured.programs.hermes-agent.desktop.enable;
    baseline =
      baseline.services.hermes-agent.gateway.enable
      && baseline.services.hermes-agent.settings == baseline.__.defaults.ai.agents.hermes-agent.settings
      && !(baseline.home.activation ? hermesProfiles);
    completeModuleDefaults = let
      defaults = baseline.__.defaults.ai.agents.hermes-agent;
      upstream = toolkit.hermes.sharedOptions {
        defaultPackage = toolkit.packages.hermes;
        defaultPackageText = "toolkit";
        defaultWorkingDirectory = baseline.home.homeDirectory;
        defaultWorkingDirectoryText = "home.homeDirectory";
      };
      interface = import ../../../Modules/nix/home/ai/agents/hermes/interface {inherit lix;};
    in
      builtins.attrNames (interface.config upstream defaults) == builtins.attrNames upstream;
    neutralProfileDefaults =
      !team.__.defaults.ai.agents.hermes-agent.gateway.multiplex
      && team.__.defaults.ai.agents.hermes-agent.kanban.profiles == ["default"];
    defaultPrograms =
      baseline.__.defaults.ai.agents.hermes-agent.package
      == baseline.programs.hermes-agent.package
      && baseline.__.defaults.ai.agents.hermes-agent.desktop.package == baseline.programs.hermes-agent.desktop.package;
    headless = let
      configured = home {
        desktop.enable = false;
      };
    in
      configured.services.hermes-agent.enable && configured.programs.hermes-agent.enable && !configured.programs.hermes-agent.desktop.enable;
    memoryDefaults =
      baseline.__.defaults.ai.agents.hermes-agent.settings.memory
      == {
        memory_enabled = true;
        user_profile_enabled = true;
        provider = "";
      };
    memoryOverride = let
      configured = home {settings.memory.memory_enabled = false;};
    in
      !configured.services.hermes-agent.settings.memory.memory_enabled
      && configured.services.hermes-agent.settings.memory.user_profile_enabled;
    defaultModel = !(baseline.services.hermes-agent.settings ? model) && production.services.hermes-agent.settings.model.default == "deepseek-flash";
    team = failures team == [];
    routes =
      settings.multiplex_profiles
      && settings.profile_routes
      == [
        {
          platform = "telegram";
          profile = "intake";
          chat_id = "123";
        }
      ];
    defaultAssignee =
      (home {
        profiles.worker = {};
        kanban.enable = true;
      }).services.hermes-agent.settings.kanban.default_assignee
      == "default";
    dispatch =
      settings.kanban.dispatch_profiles
      == ["planner" "reviewer"]
      && settings.kanban.orchestrator_profile == "planner"
      && settings.kanban.default_assignee == "planner"
      && settings.kanban.max_in_progress == 1
      && settings.kanban.max_in_progress_per_profile == 1
      && settings.kanban.auto_decompose
      && settings.auxiliary.kanban_decomposer.model == "planner-model";
    typedSettingsPrecedence = let
      configured = home (withChange {
        settings = {
          multiplex_profiles = false;
          profile_routes = [];
          kanban.dispatch_profiles = ["missing"];
        };
      });
    in
      configured.services.hermes-agent.settings.multiplex_profiles
      && configured.services.hermes-agent.settings.profile_routes == settings.profile_routes
      && configured.services.hermes-agent.settings.kanban.dispatch_profiles == settings.kanban.dispatch_profiles
      && configured.__.resolved.ai.agents.hermes-agent.derived.services.hermes-agent.settings.multiplex_profiles;
    rawSettings = settings.example.preserved;
    profileActivation =
      activation.after
      == ["hermesAgentSetup"]
      && activation.before == ["reloadSystemd"]
      && all (name: hasInfix "/profiles/${name}/config.yaml" activation.data) ["intake" "planner" "reviewer"]
      && !(hasInfix "/profiles/parked/" activation.data);
    credentialIsolation =
      hasInfix "/run/secrets/intake.env" activation.data
      && !(hasInfix "/run/secrets/main.env" activation.data);
    botLauncher = any (package: package.name == "hermes-bot-intake") team.home.packages;
    gatewayReload =
      all (trigger: trigger.drvPath != "") team.systemd.user.services.hermes-agent.Unit.X-Restart-Triggers
      && team.systemd.user.services.hermes-agent.Unit.X-Restart-Triggers != [];
    gatewayScopeExecutable = all (configured:
      any (entry: hasInfix (lix.strings.transformation.unsafeDiscardStringContext "${pkgs.systemd}/bin") entry)
      configured.systemd.user.services.hermes-agent.Service.Environment)
    [production grouped];
    activationDerivation = team.home.activationPackage.drvPath != "";
    customHome =
      hasInfix "/tmp/custom-hermes/profiles/intake/config.yaml"
      (home (withChange {
        home.path = "/tmp/custom-hermes";
      })).home.activation.hermesProfiles.data;
    defaultRoster =
      (home {
        profiles.worker = {};
        kanban.enable = true;
      }).services.hermes-agent.settings.kanban.dispatch_profiles
      == ["default" "worker"];
    pausedDispatch =
      failures (home (withChange {kanban.profiles = [];}))
      == []
      && (home (withChange {kanban.profiles = [];})).services.hermes-agent.settings.kanban.dispatch_profiles == [];
    unknownRoute = rejects (withChange {gateway.routes = [{profile = "missing";}];});
    disabledRoute = rejects (withChange {gateway.routes = [{profile = "parked";}];});
    emptySender = rejects (withChange {
      gateway.routes = [
        {
          profile = "intake";
          user_id = " ";
        }
      ];
    });
    missingMultiplexer = rejects (withChange {gateway.multiplex = false;});
    invalidWorker = rejects (withChange {kanban.profiles = ["missing"];});
    excludedAssignee = rejects (withChange {kanban.profiles = ["reviewer"];});
    invalidConcurrency = rejects (withChange {kanban.concurrency.total = 0;});
    missingGateway = rejects (withChange {gateway.enable = false;});
    invalidProfileName = rejects (withChange {profiles."../escape" = {};});
    reservedDefault = rejects (withChange {profiles.default = {};});
    implicitWorkspace = rejects (withChange {profiles.intake.documents."AGENTS.md" = "Public instructions";});
  }

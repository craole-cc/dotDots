{
  __,
  homeDirectory,
  homePath,
  definitions ? {
    receptionist = ./receptionist;
    coordinator = ./coordinator;
    developer = ./developer;
    librarian = ./librarian;
    anthropologist = ./anthropologist;
    assistant = ./assistant;
    architect = ./architect;
    scribe = ./scribe;
    intern = ./intern;
    auditor = ./auditor;
    hopper = ./hopper;
  },
  enabled,
  environmentFiles ? [],
  default ? "receptionist",
}: let
  inherit (__.attrsets.construction) genAttrs;
  inherit (__.attrsets.aggregation) recursiveUpdate;
  inherit (__.attrsets.transformation) concatMapAttrs;
  inherit (__.filesystem.access) readDir;
  inherit (__.filesystem.predicates) pathExists;
  inherit (__.lists.selection) filter;
  inherit (__.lists.transformation) unique;
  inherit (__.lists.predicates) elem;
  files = prefix: directory:
    concatMapAttrs (name: kind:
      if kind == "directory"
      then files "${prefix}/${name}" (directory + "/${name}")
      else {"${prefix}/${name}" = directory + "/${name}";}) (readDir directory);
  delegationProfiles = map (name: {
    inherit name;
    description = (load name).description or "Run a bounded task as ${name}.";
  }) (filter (name: name != default && name != "coordinator") enabled);
  load = name: let
    definition = definitions.${name};
    directory =
      if pathExists (definition + "/default.nix")
      then definition
      else dirOf definition;
    declared = import definition {inherit __ homeDirectory homePath environmentFiles delegationProfiles;};
    fallback =
      if elem name ["developer" "architect" "auditor" "librarian" "anthropologist" "assistant" "intern" "scribe"]
      then
        import ../routing/fallback.nix {
          inherit __ homePath;
          profile = name;
        }
      else {};
    capability = import ./capabilities.nix {
      inherit __ homePath;
      role = name;
    };
    bot = recursiveUpdate (recursiveUpdate declared fallback) capability;
    skills =
      if pathExists (directory + "/skills")
      then files "skills" (directory + "/skills")
      else {};
  in
    bot
    // {
      environment =
        (bot.environment or {})
        // {files = unique (environmentFiles ++ (bot.environment.files or []));};
      home =
        (bot.home or {})
        // {
          file = skills // (bot.home.file or {});
        };
    };
  root = load default;
in
  assert elem default enabled;
    root
    // {
      profiles = genAttrs (filter (name: name != default) enabled) (name: let
        profile = load name;
      in
        profile
        // {
          bot = {enable = true;} // (profile.bot or {});
        });
    }

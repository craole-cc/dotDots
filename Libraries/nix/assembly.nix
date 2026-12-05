{
  __,
  __defaults,
  name ? __defaults.names.lib,
  ...
}: let
  meta = let
    doc = ''
      Module Evaluation and System Generation

      Provides the orchestration layer for turning discovered hosts, resolved
      flake inputs, generated package sets, and assembled module lists into
      fully evaluated system configurations.

      This file is responsible for three major tasks:

      1. Evaluating NixOS/Darwin host systems via `evalModules` (`mkSystems`).
      2. Evaluating standalone Home Manager hosts via
         `home-manager.lib.homeManagerConfiguration` (`mkHomes`).
      3. Composing both into the final host-derived flake outputs (`mkHosts`),
         and generating per-system flake-style output matrices (`mkFlake`).

      ## Host routing

      Every host in `schema.hosts` declares a `class` (default `"nixos"`).
      `class` decides which builder owns the host and, in turn, which
      top-level flake output it lands under:

        class            | builder     | output key
        -----------------|-------------|----------------------
        "nixos" (default)| mkSystems   | nixosConfigurations
        "darwin"         | mkSystems   | nixosConfigurations * #TODO: We need darwinConfigurations
        "home-manager"   | mkHomes     | homeConfigurations

      * Darwin hosts still flow through `mkSystems`/`evalModules` today - see
        the `class == "darwin"` branch there for the `system.build.toplevel`
        exposure. A dedicated `darwinConfigurations` output is a natural
        follow-up once `nix-darwin`'s own top-level builder is wired in the
        same way `mkHomes` wires `homeManagerConfiguration`.

      `mkSystems` and `mkHomes` each filter `schema.hosts` down to the hosts
      they own, so a host only ever appears under exactly one output. Neither
      function needs to know the other exists - `mkHosts` is the only place
      that composes them, and `flake.nix` never sees the split at all.
    '';
    functions = {
      inherit mkFlakeArgs mkConfigurations mkUtilities mkContext mkFlake mkLayer;
      inherit (__.modules.core.construction) mkCore;
      inherit (__.modules.home.construction) mkHome;
    };
    exports = {
      local = functions;
      store = functions;
    };
  in {inherit doc exports functions;};
  inherit (__.attrsets.access) attrNames attrValues getAttrFromPath;
  inherit (__.attrsets.aggregation) mergeDisjoint mergeSafe;
  inherit (__.attrsets.construction) genAttrs listToAttrs optionalAttrs;
  inherit (__.attrsets.predicates) isDerivation;
  inherit (__.attrsets.transformation) filterAttrs mapAttrs mapAttrsRecursiveCond setAttrByPath;
  inherit (__.debug.assertions) withContext;
  inherit (__.hardware.system) getSystems;
  inherit (__.lists.access) tail;
  inherit (__.lists.construction) concatLists optional optionals;
  inherit (__.lists.predicates) all elem isIn;
  inherit (__.modules.construction) mkIf mkMerge mkOverride;
  inherit (__.modules.evaluation) evalModules extend;
  inherit (__.modules.home.users) mkUsers;
  # inherit (__.configurations.construction) mkConfigurations mkFlakeArgs;
  # inherit (__.configurations.core) mkCoreConfiguration;
  inherit (__.configurations.home) mkHomeConfiguration;
  inherit (__.modules.args) mkSpecialArgs;
  inherit (__.options.construction) mkOption mkOptionType;
  inherit (__.schema.construction) mkSchema;
  inherit (__.sources.modules) modulesByClass;
  inherit (__.strings.construction) concat;
  inherit (__.strings.transformation) toPascal;
  inherit (__.tools.construction) mkToolkit;
  inherit (__.types.combinators) attrsOfDerivedValue;

  mkFlake = config: options: let
    context = "mkFlake";
    args = mkFlakeArgs config;
    inherit (args) inputs self;

    groups = let
      cfg = optionalAttrs (options != null) options;
      builders = {
        configurations = mkConfigurations;
        utilities = mkUtilities;
        # modules = mkModules;
      };
      mkGroup = group: let
        enableAttr = "enable" + toPascal group;
        overrides = cfg.${group} or {};
        enable = overrides.enable or cfg.${enableAttr} or (__defaults.${group}.enable or true);
        defined = overrides // {inherit enable;};
        derived = args // {inherit mkCoreConfiguration;} // removeAttrs defined ["enable"];
        resolved = optionalAttrs enable (builders.${group} derived);
      in {inherit enable defined derived resolved;};
    in
      mapAttrs (name: _: mkGroup name) builders;

    flake = mergeSafe [
      (removeAttrs (args.flake or {}) ["inputs"])
      (mapAttrs (_: group: group.defined // group.resolved) groups)
      {
        inherit inputs;
        revision = self.rev or (self.dirtyRev or "unknown");
        modified = self.lastModified or 0;
        outputs = attrNames result;
      }
    ];

    sets =
      [{lib = args // {inherit flake;};}]
      ++ map (group: group.resolved) (attrValues groups);

    result = mergeDisjoint {inherit context sets;};
  in
    result;

  mkFlakeArgs = {
    inputs,
    self ? null,
    lib ? null,
    apiPath ? null,
    libPath ? null,
    srcPath ? self,
    nixpkgsTag,
  } @ args: let
    inherit (resolved.paths) src;

    resolved = {
      inherit (resolved.inputs.raw) self;
      inputs = resolveInputs inputs;
      inherit nixpkgsTag;
      lib =
        if lib != null
        then null
        else resolved.inputs.nixpkgs.lib;
      paths = {
        src =
          if srcPath != null
          then srcPath
          else args.stores.src or resolved.inputs.raw.self;
        api =
          if apiPath != null
          then apiPath
          else args.stores.api.default or (src + "/API/nix");
        lib =
          if libPath != null
          then libPath
          else args.stores.lib or (src + "/Libraries/nix");
      };
    };
  in
    import src (args // resolved);
in
  meta.exports.local
  // {
    __docs = meta.doc;
    __rootAliases = meta.exports.store;
  }

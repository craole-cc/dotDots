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
      inherit mkFlakeArgs mkSpecialArgs mkExtraSpecialArgs mkModuleArgs;
    };
    exports = {
      local = functions;
      store = functions;
    };
  in {inherit doc exports functions;};
  inherit (__.attrsets.access) attrNames attrValues getAttrFromPath;
  inherit (__.attrsets.aggregation) recursiveUpdate mergeSafe;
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
  inherit (__.modules.assembly) mkConfigurations mkUtilities;
  inherit (__.configuration.core) mkCoreConfiguration;
  inherit (__.modules.home.users) mkUsers;
  inherit (__.options.construction) mkOption mkOptionType;
  inherit (__.schema.construction) mkSchema;
  inherit (__.sources.modules) modulesByClass;
  inherit (__.sources.inputs) mkInputs;
  inherit (__.strings.construction) concat;
  inherit (__.strings.transformation) toPascal;
  inherit (__.tools.construction) mkToolkit;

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
      inputs = mkInputs inputs;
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

  # argsOf = host: let
  #   #   hostArgs = import paths.repo.src.store (
  #   #     passthru // {inherit host top;} // host
  #   #   );
  #   #   toolkit = mkToolkit {
  #   #     inherit inputs host;
  #   #     inherit (hostArgs) pkgs;
  #   #   };
  #   #   specialArgs = mkSpecialArgs {};
  #   #   extraSpecialArgs = mkExtraSpecialArgs {inherit specialArgs;};
  #   #  in hostArgs // {inherit hostArgs specialArgs extraSpecialArgs;};
  #   specialArgs = mkSpecialArgs {};
  #   # extraSpecialArgs
  # in {};

  mkSpecialArgs = {
    names ? __defaults.names,
    paths ? __defaults.paths or {},
    libName ? names.lib or "lix",
    srcName ? names.top or "dots",
    top ? srcName,
    srcPath ? paths.repo.src.store,
    src ? srcPath,
    inputs,
    api ? null,
    schema ? mkSchema {inherit api;},
    hosts ? schema.hosts or {},
    hostName ? host.name or "example",
    host ? {},
    extra ? {},
    ...
  } @ args: let
    resolved = {
      inherit inputs top;
      extraArgs = removeAttrs args [];
      paths = recursiveUpdate resolved.paths paths;
      host = import src (recursiveUpdate host hosts.${hostName});
      libraries = let
        lix = __;
        toolkit = mkToolkit {inherit (resolved) inputs host pkgs;};
        home-manager = inputs.home-manager.lib.hm or {};
      in {
        inherit lix toolkit home-manager;
        all = mergeSafe [home-manager lix toolkit];
      };
      modules = modulesByClass inputs;
    };
  in
    removeAttrs (resolved // {${libName} = resolved.libraries.all;}) [
      # Pass only the host context as extra module arguments. The module
      # system owns these names; forwarding hostArgs wholesale would
      # shadow evaluator values, expose incomplete state, or cause cycles.
      "config" #? Evaluated configuration; passing it back would be recursive.
      "lib" #? Supplied by the module system and extended separately for Home Manager.
      name #? Replaced below with the toolkit-augmented library namespace.
      "name" #? Module identity supplied by the evaluator, not a host special argument.
      "options" #? Evaluated option declarations; these belong to this module evaluation.
      "pkgs" #? Package set is supplied by the evaluator and must match its platform/config.
    ];

  mkExtraSpecialArgs = specialArgs:
    specialArgs
    // optionalAttrs specialArgs.libraries.home-manager.hm.dag {
      inherit (specialArgs.libraries.home-manager.hm.dag) entryBefore entryBetween entryAfter;
    };

  mkModuleArgs = {
    config,
    host ? null,
    top ? __defaults.names.top,
    dom,
    sub ? null,
    mod,
    kind ?
      if sub == "core"
      then dom
      else null,
    name ? mod,
  }: let
    # `config.<top>.resolved` is the only place the resolved namespace is
    # spelled out; callers read it back as `context.resolved`.
    resolved = config.${top}.resolved;

    derived = rec {
      path =
        [top "resolved" dom]
        ++ (optionals (sub != null) [sub])
        ++ [mod];
      cfg = (getAttrFromPath path config).defined;
    };

    flags = let
      ice = resolved.interface or {};

      windowManagers = ice.windowManager or null;
      desktopEnvironments = ice.desktopEnvironment or null;
      panels = ice.panels.active or null;

      maybeWaylandWM = wm:
        (windowManagers == wm)
        || config.programs.${wm}.enable or false
        || config.wayland.windowManager.${wm}.enable or false;

      desktops = optionals (host != null) (host.interface.desktops or []);
      mkWantsDesktop = name: value: {condition = isIn name desktops || value == name;};
      mkWants = name: value: {condition = isIn name value;};
    in {
      inherit desktopEnvironments ice panels windowManagers;
      wm = windowManagers;
      de = desktopEnvironments;
      bar = panels;

      hasHyprland = maybeWaylandWM "hyprland";
      hasNiri = maybeWaylandWM "niri";
      hasLabwc = maybeWaylandWM "labwc";
      hasMango = maybeWaylandWM "mango";

      isWayland = resolved.interface.displayProtocol == "wayland";
      wantsCosmic = mkWantsDesktop "cosmic" desktopEnvironments;
      wantsDmsShell = mkWants ["dms-shell" "dux-shell"] panels;
      wantsGnome = mkWantsDesktop "gnome" desktopEnvironments;
      wantsHyprland = mkWantsDesktop "hyprland" windowManagers;
      wantsNiri = mkWantsDesktop "niri" windowManagers;
      wantsPlasma = mkWantsDesktop "plasma" desktopEnvironments;
      #TODO: Add wantsCatppuccin (condition is if isIn "catppuccin"theme.mode.<mode>.palette)
    };

    ctx = {
      inherit config derived dom kind mod name resolved sub top;
      inherit (derived) path cfg;
      inherit
        (flags)
        bar
        de
        desktopEnvironments
        hasHyprland
        hasNiri
        ice
        panels
        isWayland
        wantsCosmic
        wantsDmsShell
        wantsGnome
        wantsHyprland
        wantsNiri
        wantsPlasma
        windowManagers
        wm
        ;
    };
  in
    ctx // {inherit ctx;};
in
  meta.exports.local
  // {
    __docs = meta.doc;
    __rootAliases = meta.exports.store;
  }

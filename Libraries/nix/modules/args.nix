{
  __,
  __defaults,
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
      mkContext = mkModuleArgs;
    };
    exports = {
      local = functions;
      store = functions;
    };
  in {inherit doc exports functions;};
  inherit (__.attrsets.access) getAttrFromPath;
  inherit (__.attrsets.construction) optionalAttrs;
  inherit (__.attrsets.aggregation) mergeSafe;
  inherit (__.lists.construction) optional optionals;
  inherit (__.lists.transformation) filter;
  inherit (__.lists.predicates) isIn;
  inherit (__.sources.inputs) mkInputs mkLib mkLibs;
  inherit (__.tools.construction) mkToolkit;

  mkFlatLib = {
    libraries,
    order ? ["nixpkgs" "home-manager"],
  }:
    mergeSafe (
      map (n: libraries.${n}) (filter (n: libraries ? ${n}) order)
      ++ [
        (removeAttrs __ ["extend" "seed" "__unfix__" "unfix" "__rootAliases"])
        (removeAttrs libraries ["default"])
      ]
    );

  mkFlakeArgs = {
    apiPath ? args.api or null,
    host ? {},
    inputs ? {},
    libName ? args.names.lib or __defaults.names.lib,
    libPath ? args.libDir or null,
    pkgs ? null,
    self ? null,
    srcName ? args.names.src or __defaults.names.src,
    srcPath ? args.src or null,
    ...
  } @ args: let
    resolved = {
      inputs = mkInputs (
        {inputs = inputs.__meta.defined or inputs;}
        // removeAttrs args [
          "api"
          "apiPath"
          "host"
          "inputs"
          "libName"
          "libPath"
          "pkgs"
          "self"
          "src"
          "srcName"
          "srcPath"
        ]
      );
      libraries =
        mkLibs resolved.inputs
        // {
          toolkit = mkToolkit {
            inherit (resolved) inputs;
            inherit host pkgs;
          };
          "${libName}" = __;
        };
      lib = mkLib {
        inherit (resolved) inputs;
        lib = args.lib or null;
      };
    };
    inherit (resolved) libraries;
  in
    {
      inherit (resolved) lib inputs;
      libraries = libraries // {default = mkFlatLib {inherit libraries;};};
      self =
        if self != null
        then self
        else resolved.inputs.__meta.defined.self or null;
    }
    // optionalAttrs (args ? inputMap) {inherit (args) inputMap;}
    // optionalAttrs (args ? nixpkgsTag) {inherit (args) nixpkgsTag;}
    // optionalAttrs (srcPath != null) {paths.repo.src.store = srcPath;}
    // optionalAttrs (apiPath != null) {paths.repo.api.default.store = apiPath;}
    // optionalAttrs (libPath != null) {paths.repo.lib.default.store = libPath;}
    // {
      names =
        (__defaults.names or {})
        // (args.names or {})
        // optionalAttrs (srcName != null) {src = srcName;}
        // optionalAttrs (libName != null) {lib = libName;};
    };

  mkSpecialArgs = {
    host,
    top ? __defaults.names.top or "_",
    extraArgs ? {},
    ...
  } @ args: let
    flake = mkFlakeArgs args;
    src =
      flake.paths.repo.src.store
      or args.paths.repo.src.store
      or __defaults.paths.repo.src.store;

    context = import src (args // flake // {inherit host top;} // host);

    # Second pass, now that the host's own `pkgs` exists. The first pass's
    # toolkit is lazy and never forced, so its `mkAll` fallback never runs.
    resolved = mkFlakeArgs (args // {inherit (context) pkgs;});
    inherit (resolved) libraries;
  in
    removeAttrs context [
      # Pass only the host context as extra module arguments. The module
      # system owns these names; forwarding hostArgs wholesale would
      # shadow evaluator values, expose incomplete state, or cause cycles.
      "config" #? Evaluated configuration; passing it back would be recursive.
      "lib" #? Owned by the module system; `libraries` carries the resolved libs, and Home Manager's extended lib is built in `mkExtraSpecialArgs`.
      "name" #? Module identity supplied by the evaluator, not a host special argument.
      "options" #? Evaluated option declarations; these belong to this module evaluation.
      "pkgs" #? Package set is supplied by the evaluator and must match its platform/config.
    ]
    // {
      inherit libraries;
      inherit (libraries) toolkit;
      "${flake.names.lib}" = libraries.default;
      __ = libraries.default;
    }
    // extraArgs;

  mkExtraSpecialArgs = args: let
    specialArgs = args.specialArgs or (mkSpecialArgs args);
    lib = specialArgs.libraries.default;
  in
    specialArgs
    // {
      inherit lib;
      inherit (lib.dag) entryBefore entryBetween entryAfter;
    };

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
    cfgTop = config.${top};
    inherit (cfgTop) resolved;

    derived = {
      path = [top "resolved" dom] ++ (optional (sub != null) sub) ++ [mod];
      cfg = (getAttrFromPath derived.path config).defined;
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
      inherit cfgTop config derived dom kind mod name resolved sub top;
      inherit (derived) path cfg;
      inherit (flags) bar de desktopEnvironments hasHyprland hasNiri ice panels isWayland wantsCosmic wantsDmsShell wantsGnome wantsHyprland wantsNiri wantsPlasma windowManagers wm;
    };
  in
    ctx // {inherit ctx;};
in
  meta.exports.local
  // {
    __docs = meta.doc;
    __rootAliases = meta.exports.store;
  }

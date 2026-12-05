{
  _,
  _default,
  name ? _default.names.lib,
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
      inherit mkConfig mkConfigurations mkUtilities mkContext mkFlake mkLayer;
      inherit (_.modules.core.construction) mkCore;
      inherit (_.modules.home.construction) mkHome;
    };
    exports = {
      local = functions;
      store = functions;
    };
  in {inherit doc exports functions;};
  inherit (_.attrsets.access) attrNames attrValues getAttrFromPath;
  inherit (_.attrsets.aggregation) mergeDisjoint mergeSafe;
  inherit (_.attrsets.construction) genAttrs listToAttrs optionalAttrs;
  inherit (_.attrsets.predicates) isDerivation;
  inherit (_.attrsets.transformation) filterAttrs mapAttrs mapAttrsRecursiveCond setAttrByPath;
  inherit (_.debug.assertions) withContext;
  inherit (_.hardware.system) getSystems;
  inherit (_.lists.access) tail;
  inherit (_.lists.construction) concatLists optional optionals;
  inherit (_.lists.predicates) all elem isIn;
  inherit (_.modules.construction) mkIf mkMerge mkOverride;
  inherit (_.modules.evaluation) evalModules extend;
  inherit (_.modules.home.users) mkUsers;
  inherit (_.modules.types.users) mkUsers;
  inherit (_.configurations.args) mkFlakeArgs;
  inherit (_.configurations.core) mkCoreConfiguration;
  inherit (_.configurations.home) mkHomeConfiguration;
  inherit (_.modules.args) mkSpecialArgs;
  inherit (_.options.construction) mkOption mkOptionType;
  inherit (_.schema.construction) mkSchema;
  inherit (_.sources.modules) modulesByClass;
  inherit (_.strings.construction) concat;
  inherit (_.strings.transformation) toPascal;
  inherit (_.tools.construction) mkToolkit;
  inherit (_.types.combinators) attrsOfDerivedValue;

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
        enable = overrides.enable or cfg.${enableAttr} or (_default.${group}.enable or true);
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

  # mkModules = {paths ? _default.paths, ...}: let
  #   inherit (paths.store.mod) core home;
  # in {
  #   nixosModules.default = core;
  #   homeModules.default = home;
  # };

  #> Every host whose `class` (default `"nixos"`) matches `class`.
  hostsByClass = {
    hosts,
    class,
  }:
    filterAttrs (_: host: (host.class or "nixos") == class) hosts;

  mkConfigurations = {
    inputs ? _default.inputs or null,
    paths ? _default.paths,
    top ? _default.names.top or "_",
    schema ? passthru.schema or mkSchema {},
    hosts ? schema.hosts or {},
    ...
  } @ passthru: let
    # Home is wired again, but Modules/nix/home/default.nix explicitly imports
    # only modules already migrated to the mkContext/mkConfig contract.
    wireHome = true; # TODO: This is not something we want to keep

    inherit (inputs.home-manager.lib) hm homeManagerConfiguration;
    lib = extend (_self: _super: {inherit hm;});
    classes = modulesByClass inputs;

    # mkArgs = host: let
    #   hostArgs = import paths.repo.src.store (
    #     passthru // {inherit host top;} // host
    #   );

    #   toolkit = mkToolkit {
    #     inherit inputs host;
    #     inherit (hostArgs) pkgs;
    #   };

    #   specialArgs = mkSpecialArgs {};
    #   extraSpecialArgs = mkExtraSpecialArgs {inherit specialArgs;};
    # in
    #   hostArgs // {inherit hostArgs specialArgs extraSpecialArgs;};

    types = let
      of = class:
        hostsByClass {
          inherit hosts;
          inherit class;
        };
    in {
      nixos = of "nixos";
      darwin = of "darwin";
      home = of "home-manager";
    };

    /**
    Build the per-class input module set.

    Accepts either a bare class name or an attrset describing the class
    and (optionally) overriding inputs.

    # Type
    - `modulesOf` :: (String | { class :: String, inputs :: Attrs }) -> Modules

    # Arguments

    - `arg`
      - A `String` representing the class (`"nixos"`, `"darwin"`, `"home-manager"`).
        Ambient `inputs` from the enclosing scope are used.
      - An attrset `{ class = String; inputs = Attrs; }`. Both fields are
        optional: `class` defaults to `"nixos"`, `inputs` falls back to
        the ambient `inputs`.

    # Example

    ```nix
    modulesOf {}
    modulesOf "darwin"
    modulesOf { class = "darwin"; }
    modulesOf { class = "home-manager"; inputs = myInputs; }
    ```
    */
    modulesOf = class: (modulesByClass inputs).${class};
    # modulesOf = arg:
    #   mkInputModules {
    #     class =
    #       if isString arg
    #       then arg
    #       else arg.class or "nixos";
    #     inputs = arg.inputs or inputs;
    #   };

    mkSystem = host: let
      class = host.class or "nixos";
      args = mkArgs host;
      inherit (args) specialArgs;
      inputModules = classes.${class};

      core = optionalAttrs wireHome {
        home-manager = {
          inherit (args) extraSpecialArgs;
          backupFileExtension = "hm-backup";
          overwriteBackup = true;
          useGlobalPkgs = true;
          useUserPackages = true;
          users = mkUsers {
            inherit inputs host;
            modules = inputModules.home;
          };
        };
      };
      evaluated = evalModules {
        specialArgs =
          specialArgs
          // {
            inherit (inputModules) modulesPath baseModules;
            modules = removeAttrs (inputModules // {hostModules = core;}) ["aliased"];
          };

        modules =
          inputModules.base
          ++ inputModules.core
          ++ [core]
          ++ (host.imports or [])
          ++ [paths.repo.mod.default.store]
          ++ [{config._module.args = specialArgs;}];
      };
    in
      if class == "darwin"
      then evaluated // {system = evaluated.config.system.build.toplevel;}
      else evaluated;

    mkManager = name: host: let
      args = mkArgs host;
      users = let
        specs = mkUsers {
          inherit host inputs;
          modules = classes.home-manager.homeModules;
          standalone = true;
        };
        primary = let
          names = attrNames specs;
          primaryName = host.users.primary.name or null;
        in
          assert withContext {
            name = "mkHosts";
            context = "resolving the interactive user for host '${name}' (class = \"home-manager\")";
            assertion = primaryName != null && elem primaryName names;
            message = "host.users.primary.name must be set to one of: ${concat ", " names}";
          }; primaryName;
        modules = [specs.${primary}];
      in {
        inherit specs modules;
      };
    in
      homeManagerConfiguration {
        inherit (users) modules;
        inherit (args) pkgs extraSpecialArgs;
      };
  in
    optionalAttrs (types.nixos != {}) {
      nixosConfigurations =
        mapAttrs (
          name: sys:
            mkSystem (
              sys
              // {
                modules =
                  (sys.modules or [])
                  ++ (optional (name == "default") {
                    fileSystems."/" = {
                      device = "/dev/null";
                      fsType = "ext4";
                    };
                  });
              }
            )
        )
        types.nixos;
    }
    // optionalAttrs (types.darwin != {}) {
      darwinConfigurations = mapAttrs (_: mkSystem) types.darwin;
    }
    // optionalAttrs (wireHome && types.home != {}) {
      homeConfigurations = mapAttrs mkManager types.home;
    };

  mkUtilities = {
    inputs ? {},
    hosts ? schema.hosts or {},
    paths ? _default.paths or {},
    schema ? _default.schema or {},
    ...
  } @ passthru: let
    systems = getSystems {
      inherit hosts;
      inherit (inputs) nixpkgs;
      inherit (inputs.nixpkgs) legacyPackages;
    };
    inherit (systems) pkgsFor derived all;

    fn = {
      system,
      pkgs,
      host ? null,
    }: let
      toolkit = mkToolkit {
        inherit inputs pkgs;
        host =
          if host == null
          then {}
          else host;
      };
    in
      import paths.repo.mod.global.store (
        passthru
        // {
          inherit pkgs system toolkit;
          ${name} = _ // {inherit toolkit;};
        }
        // optionalAttrs (host != null) {
          inherit host;
          inherit (host) paths;
        }
      );

    systemHosts = system:
      filterAttrs (_: host: host.system == system) hosts;

    hostShells = system: let
      matching = systemHosts system;
      pkgs = pkgsFor system;
      defaultShell = (fn {inherit pkgs system;}).devShells.default;
    in
      listToAttrs (
        [
          {
            name = "default";
            value = defaultShell;
          }
        ]
        ++ concatLists (
          map (
            hostName: let
              host = matching.${hostName};
              outputs = fn {inherit host pkgs system;};
            in
              map
              (shellName: {
                name = "${hostName}-${shellName}";
                value = outputs.devShells.${shellName};
              })
              (attrNames outputs.devShells)
          )
          (attrNames matching)
        )
      );

    representative = fn {
      system = derived;
      pkgs = pkgsFor derived;
    };
  in
    {
      templates = import paths.repo.kit.default.store;
    }
    // genAttrs
    (attrNames representative)
    (
      name:
        if name == "devShells"
        then genAttrs all hostShells
        else
          mapAttrs (_: outputs: outputs.${name}) (
            genAttrs all (
              system:
                fn {
                  inherit system;
                  pkgs = pkgsFor system;
                }
            )
          )
    );

  /**
  Wrap every leaf of an attrset in `mkOverride priority`, so layers of
  different priority still merge key by key. Derivations and string-coercible
  records remain atomic leaves.

  # Type
  mkLayer :: int -> AttrSet -> AttrSet
  */
  mkLayer = priority:
    mapAttrsRecursiveCond
    (value: !(value ? _type) && !(isDerivation value) && !(value ? outPath) && !(value ? __toString))
    (_path: value: mkOverride priority value);

  # Local baselines and resolutions use the defined option shape. Baselines
  # are exported even when disabled; resolutions are applied before gating
  # outputs so they can determine whether the module is enabled.
  mkConfig = {
    predicate ? null,
    outputs,
    options ? {},
    defaults ? {},
    resolutions ? {},
    context,
  }: let
    inherit (context) path cfg top;
    condition =
      if predicate != null
      then predicate
      else cfg.enable or true;
    resolved = mkIf condition outputs;
  in {
    options = setAttrByPath path {
      defined = options;
      derived = mkOption {
        description = "Effective module outputs, preserving list contributions and module priorities";
        type = attrsOfDerivedValue;
        default = {};
      };
    };
    config = mkMerge [
      resolved
      {${top}.outputs = resolved;}
      (setAttrByPath (path ++ ["derived"]) resolved)
      (setAttrByPath (path ++ ["defined"]) resolutions)
      (optionalAttrs (defaults != {}) (
        setAttrByPath ([top "defaults"] ++ tail (tail path)) defaults
      ))
    ];
  };

  mkContext = {
    config,
    host ? null,
    top ? _default.names.top,
    dom,
    sub ? null,
    mod,
    kind ?
      if sub == "core"
      then dom
      else null,
    name ? mod,
  }: let
    derived = rec {
      path =
        [top "resolved" dom]
        ++ (optionals (sub != null) [sub])
        ++ [mod];
      cfg = (getAttrFromPath path config).defined;
    };

    resolved = let
      cfg = getAttrFromPath [top "resolved"] config;
      dom = cfg.${dom} or {};
      ice = cfg.interface or {};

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

      isWayland = config._.resolved.interface.displayProtocol == "wayland";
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
        (resolved)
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

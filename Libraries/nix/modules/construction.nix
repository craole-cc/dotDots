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
      inherit mkConfig mkConfigurations mkUtilities mkContext mkFlake mkLayer;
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
  inherit (__.options.construction) mkOption mkOptionType;
  inherit (__.schema.construction) mkSchema;
  inherit (__.sources.modules) mkInputModules;
  inherit (__.strings.construction) concat;
  inherit (__.strings.transformation) toPascal;
  inherit (__.tools.construction) mkToolkit;
  inherit (__.types.combinators) attrsOf listOf;
  inherit (__.types.predicates) isAttrs isList;
  inherit (__.types.primitives) anything;

  derivedValueType = mkOptionType {
    name = "derived module output";
    description = "recursively merged module output with concatenated lists";
    check = _value: true;
    merge = location: definitions: let
      values = map (definition: definition.value) definitions;
      isPlainAttrs = value:
        isAttrs value
        && !(isDerivation value)
        && !(value ? _type)
        && !(value ? outPath)
        && !(value ? __toString);
    in
      if all isPlainAttrs values
      then (attrsOf derivedValueType).merge location definitions
      else if all isList values
      then (listOf anything).merge location definitions
      else anything.merge location definitions;
  };

  mkHostArgs = {
    inputs,
    paths,
    top,
    passthru,
  }: host: let
    hostArgs = import paths.repo.src.store (
      passthru // {inherit host top;} // host
    );
    toolkit = mkToolkit {
      inherit inputs host;
      inherit (hostArgs) pkgs;
    };
    specialArgs = mergeSafe [
      (removeAttrs hostArgs ["config" "lib" name "name" "options" "pkgs"])
      {
        inherit toolkit;
        ${name} = __ // {inherit toolkit;};
      }
    ];
  in
    hostArgs // {inherit hostArgs specialArgs toolkit;};

  mkFlake = args: opts: let
    context = "mkFlake";

    inherit (args) inputs;
    inherit (args.paths.store.mod) core home;

    groups = let
      cfg = optionalAttrs (opts != null) opts;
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

    flake = let
      self = args.inputs.self or args.self;
    in
      mergeSafe [
        (removeAttrs (args.flake or {}) ["inputs"])
        (mapAttrs (_: group: group.defined // group.resolved) groups)
        {
          inherit inputs;
          revision = self.rev or self.dirtyRev or "unknown";
          modified = self.lastModified or 0;
          outputs = attrNames (mergeDisjoint {inherit context sets;});
        }
      ];

    mkDots = {
      inputs,
      self ? inputs.self,
      lib ? inputs.${nixpkgsTag}.lib,
      api,
      nixpkgsTag,
      opts ? {},
    }: let
      ctx = import args.paths.repo.src.store {
        inherit self nixpkgsTag lib;
        inputs = args.inputs.raw // inputs;
        paths.repo.api.default.store = api;
      };
    in
      ctx.libraries.default.modules.construction.mkFlake ctx opts;

    mkSpecialArgs = {
      pkgs,
      host ? {},
      srcName ? __defaults.names.top or "_",
      libName ? __defaults.names.lib or "lix",
      ...
    } @ extraArgs: let
      toolkit = mkToolkit {inherit host inputs pkgs;};
      lix = mergeSafe [
        __
        {inherit toolkit;}
        (removeAttrs extraArgs ["pkgs" "host" "srcName" "libName"])
      ];
    in
      {
        top = srcName;
        inherit lix host inputs toolkit;
        inherit (args) paths names;
      }
      // {${libName} = lix;};

    mkCoreConfiguration = {
      nixpkgs ? inputs.nixpkgs,
      host,
      specialArgs ? {},
      modules ? [],
      ...
    } @ extra: let
      hostArgs =
        mkHostArgs {
          inherit inputs;
          inherit (args) paths;
          top = __defaults.names.top or "_";
          passthru = args;
        }
        host;
      classified = mkInputModules {
        class = "nixos";
        inherit inputs;
      };
    in
      nixpkgs.lib.nixosSystem (
        removeAttrs extra ["nixpkgs" "host"]
        // {
          inherit (host) system;
          specialArgs =
            hostArgs.specialArgs
            // {modules = classified;}
            // specialArgs;
          modules = classified.coreModules ++ [core] ++ modules;
        }
      );

    mkHomeConfiguration = {
      system ? "x86_64-linux",
      pkgs ? inputs.nixpkgs.legacyPackages.${system},
      host ? {},
      extraSpecialArgs ? {},
      modules ? [],
      ...
    } @ extra:
      inputs.home-manager.lib.homeManagerConfiguration (
        removeAttrs extra ["system" "host"]
        // {
          inherit pkgs;
          extraSpecialArgs = mkSpecialArgs {inherit pkgs host;} // extraSpecialArgs;
          modules = [home] ++ modules;
        }
      );
    lib = {
      inherit
        flake
        mkSpecialArgs
        mkCoreConfiguration
        mkHomeConfiguration
        mkDots
        ;
    };
    sets =
      [{lib = args // lib;}]
      ++ map (group: group.resolved) (attrValues groups);
  in
    mergeDisjoint {inherit context sets;};

  # mkModules = {paths ? __defaults.paths, ...}: let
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
    inputs ? __defaults.inputs or null,
    paths ? __defaults.paths,
    top ? __defaults.names.top or "_",
    schema ? passthru.schema or mkSchema {},
    hosts ? schema.hosts or {},
    ...
  } @ passthru: let
    # Home is wired again, but Modules/nix/home/default.nix explicitly imports
    # only modules already migrated to the mkContext/mkConfig contract.
    wireHome = true; # FIXME: This is not something we want to keep

    inherit (inputs.home-manager.lib) hm homeManagerConfiguration;
    lib = extend (_self: _super: {inherit hm;});

    mkArgs = host: let
      hostArgs = import paths.repo.src.store (
        passthru // {inherit host top;} // host
      );

      toolkit = mkToolkit {
        inherit inputs host;
        inherit (hostArgs) pkgs;
      };

      specialArgs = mergeSafe [
        (removeAttrs hostArgs [
          # Pass only the host context as extra module arguments. The module
          # system owns these names; forwarding hostArgs wholesale would
          # shadow evaluator values, expose incomplete state, or cause cycles.
          "config" #? Evaluated configuration; passing it back would be recursive.
          "lib" #? Supplied by the module system and extended separately for Home Manager.
          name #? Replaced below with the toolkit-augmented library namespace.
          "name" #? Module identity supplied by the evaluator, not a host special argument.
          "options" #? Evaluated option declarations; these belong to this module evaluation.
          "pkgs" #? Package set is supplied by the evaluator and must match its platform/config.
        ])
        {
          inherit toolkit;
          ${name} = __ // {inherit toolkit;};
        }
      ];

      extraSpecialArgs =
        specialArgs
        // {
          inherit lib;
          inherit (lib.hm.dag) entryBefore entryBetween entryAfter;
        };
    in
      hostArgs // {inherit hostArgs specialArgs extraSpecialArgs;};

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

    #> Per-class module set. `class` is `"nixos"`/`"darwin"` for
    #> `mkSystem`, `"home-manager"` for `mkHomeHost`.
    modulesOf = class: mkInputModules {inherit class inputs;};

    mkSystem = host: let
      class = host.class or "nixos";
      args = mkArgs host;
      inherit (args) specialArgs;

      classified = modulesOf class;
      core = optionalAttrs wireHome {
        home-manager = {
          inherit (args) extraSpecialArgs;
          backupFileExtension = "hm-backup";
          overwriteBackup = true;
          useGlobalPkgs = true;
          useUserPackages = true;
          users = mkUsers {
            inherit inputs host;
            modules = classified.homeModules;
          };
        };
      };
      evaluated = evalModules {
        specialArgs =
          specialArgs
          // {
            inherit (classified) modulesPath baseModules;
            modules = classified // {hostModules = core;};
          };

        modules =
          classified.baseModules
          ++ classified.coreModules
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
          modules = (modulesOf "home-manager").home;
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
    paths ? __defaults.paths or {},
    schema ? __defaults.schema or {},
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
          ${name} = __ // {inherit toolkit;};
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
        type = attrsOf derivedValueType;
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

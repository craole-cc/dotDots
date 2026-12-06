{
  __,
  __defaults,
  ...
}: let
  meta = {
    doc = ''
      Build the host-specific core module list used during system evaluation.

      Produces the base module stack for a host by combining low-level hardware,
      networking, environment, services, programs, users, and home-manager glue.
      The result is returned as a module list suitable for `evalModules`.

      # Args:
      host: The enriched host definition.
      nixpkgs: The resolved nixpkgs source/configuration attrset.
      inputs: Canonically resolved flake inputs.
      modules: Resolved input-provided module sets.
      specialArgs: Extra arguments forwarded into module evaluation.

      # Returns:
      A list of modules for the target host, including any host-local imports.
    '';

    exports = {
      internal = {
        inherit mkCoreConfiguration mkCoreConfigurations mkCoreModules mkStagedCore;
        mkStaged = mkStagedCore;
        mkModules = mkCoreModules;
        mkConfiguration = mkCoreConfiguration;
      };
      external = {inherit mkCoreConfiguration mkCoreConfigurations mkCoreModules;};
    };
  };

  inherit (__.modules.construction) mkHome mkIf;
  inherit (__.attrsets.construction) optionalAttrs;
  inherit (__.attrsets.transformation) mapAttrs;
  inherit (__.modules.evaluation) evalModules;
  inherit (__.modules.home) mkHomeModules;
  inherit (__.modules.home.users) mkUsers;

  mkStagedCore = {
    top ? __defaults.names.top,
    condition ? true,
    payload,
  }: [
    (mkIf condition payload)
    {${top}.outputs = mkIf condition payload;}
  ];

  /**
  Build the host-specific core module list used during system evaluation.

  Produces the base module stack for a host by combining low-level hardware,
  networking, environment, services, programs, users, and home-manager glue.
  The result is returned as a module list suitable for `evalModules`.

  # Args:
    host: The enriched host definition.
    nixpkgs: The resolved nixpkgs source/configuration attrset.
    inputs: Canonically resolved flake inputs.
    modules: Resolved input-provided module sets.
    specialArgs: Extra arguments forwarded into module evaluation.

  # Returns:
    A list of modules for the target host, including any host-local imports.
  */
  mkCoreModules = {
    host,
    inputs,
    modules,
    specialArgs,
    tree ? {},
    ...
  }: [
    # {inherit nixpkgs;}
    (mkHome {
      inherit host specialArgs inputs tree;
      modules = modules.home;
    })
  ];

  mkCoreConfigurations = {
    inputs,
    hosts,
    paths,
    mkArgs,
    modulesOf,
    wireHome ? true,
  }:
    mapAttrs (
      _name: host: let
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
        (
          if class == "darwin"
          then evaluated // {system = evaluated.config.system.build.toplevel;}
          else evaluated
        )
        // {hostSystem = host.system;}
    )
    hosts;

  mkCoreConfiguration = {
    specialArgs,
    extraModules ? [],
  }: let
    inherit (specialArgs) host inputs paths;
    inherit (inputs.nixpkgs.lib) nixosSystem;
    modules = specialArgs.modules.nixos;
  in
    nixosSystem {
      inherit (host) system;
      specialArgs = specialArgs // {inherit modules;};
      modules =
        modules.coreModules
        ++ [(paths.store.mod or paths).core]
        ++ extraModules;
    };
in
  with meta.exports;
    internal
    // {
      __doc = meta.doc;
      __rootAliases = external;
    }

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

    exports = rec {
      internal =
        external
        // {
          mkCore = mkCoreConfiguration;
        };
      external = {
        inherit mkCoreConfiguration;
      };
    };
  };

  inherit (__.modules.construction) mkHome mkIf;
  inherit (__.modules.args) mkExtraSpecialArgs;

  mkStaged = {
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
  mkModules = {
    host,
    # nixpkgs,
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
      modules = modules.core ++ [paths.core] ++ extraModules;
    };
in
  with meta.exports;
    internal
    // {
      __doc = meta.doc;
      __rootAliases = external;
    }

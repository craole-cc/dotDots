{__, ...}: let
  __doc = ''
    Produce the complete Home Manager option block for the current host.

    Configures Home Manager to reuse the system package set, forward shared
    special arguments, and generate per-user configurations through the
    home user builder.

    # Args:
    host: The current host definition.
    specialArgs: Arguments forwarded into Home Manager modules.
    inputs: Canonically resolved flake inputs.
    modules: Resolved Home Manager module set.
    tree: Repository tree metadata used by downstream user builders.

    # Returns:
    A module fragment defining the `home-manager` configuration block.
  '';
  __exports = {
    internal = {
      inherit mkHomeConfiguration mkHomeModules;
      mkModules = mkHomeModules;
      mkConfiguration = mkHomeConfiguration;
      inherit (__.modules.home.control) mkKeyboard;
      inherit (__.modules.home.environment) mkLocale;
      inherit (__.modules.home.paths) mkUserPath mkSessionPaths;
      inherit (__.modules.home.users) mkUsers;
      inherit (__.modules.home.style) mkStyle;
    };
    external = {inherit mkHomeConfiguration mkHomeModules;};
  };

  inherit (__.modules.home.users) mkUsers;
  inherit (__.modules.evaluation) extend;

  /**
  Produce the complete Home Manager option block for the current host.

  Configures Home Manager to reuse the system package set, forward shared
  special arguments, and generate per-user configurations through the
  home user builder.

  # Args:
    host: The current host definition.
    specialArgs: Arguments forwarded into Home Manager modules.
    inputs: Canonically resolved flake inputs.
    modules: Resolved Home Manager module set.
    tree: Repository tree metadata used by downstream user builders.

  # Returns:
    A module fragment defining the `home-manager` configuration block.
  */
  mkHomeModules = {
    host,
    specialArgs,
    inputs,
    modules,
    backupFileExtension ? "hm-backup",
    overwriteBackup ? true,
    useGlobalPkgs ? true,
    useUserPackages ? true,
    ...
  }: {
    home-manager = {
      inherit
        backupFileExtension
        overwriteBackup
        useGlobalPkgs
        useUserPackages
        ;
      extraSpecialArgs =
        mkExtraSpecialArgs {inherit specialArgs;}
        specialArgs
        // {
          lib = extend (_self: _super: {
            hm = inputs.home-manager.lib.hm or {};
          });
        };
      users = mkUsers {inherit inputs modules host;};
    };
  };

  mkHomeConfiguration = {
    specialArgs,
    extraModules,
    ...
  }: let
    inherit (specialArgs) inputs paths;
    inherit (inputs.home-manager.lib) homeManagerConfiguration;
    # modules = specialArgs.modules.home;
  in
    homeManagerConfiguration {
      # inherit pkgs;
      extraSpecialArgs = mkExtraSpecialArgs {inherit specialArgs;};
      # modules = modules.home ++ [paths.home] ++ extraModules;
      modules = [paths.home] ++ extraModules;
    };
in
  __exports.internal
  // {
    inherit __doc;
    __rootAliases = __exports.external;
  }

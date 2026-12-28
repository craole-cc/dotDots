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
      inherit mkHomeConfiguration mkHomeConfigurations mkHomeModules;
      mkModules = mkHomeModules;
      mkConfiguration = mkHomeConfiguration;
      inherit (__.modules.home.control) mkKeyboard;
      inherit (__.modules.home.environment) mkLocale;
      inherit (__.modules.home.paths) mkUserPath mkSessionPaths;
      inherit (__.modules.home.users) mkUsers;
      inherit (__.modules.home.style) mkStyle;
    };
    external = {inherit mkHomeConfiguration mkHomeConfigurations mkHomeModules;};
  };

  inherit (__.attrsets.access) attrNames;
  inherit (__.attrsets.transformation) mapAttrs;
  inherit (__.debug.assertions) withContext;
  inherit (__.lists.predicates) isIn;
  inherit (__.modules.args) mkExtraSpecialArgs;
  inherit (__.modules.construction) mkDefault;
  inherit (__.modules.home.users) mkUsers;
  inherit (__.strings.construction) concat;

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
      inherit backupFileExtension overwriteBackup useGlobalPkgs useUserPackages;
      extraSpecialArgs = mkExtraSpecialArgs {inherit specialArgs;};
      sharedModules = [
        {
          manual = {
            manpages.enable = mkDefault false;
            html.enable = mkDefault false;
            json.enable = mkDefault false;
          };
        }
      ];
      users = mkUsers {inherit inputs modules host;};
    };
  };

  mkHomeConfiguration = {
    specialArgs,
    system ? specialArgs.host.system or "x86_64-linux",
    pkgs ? specialArgs.inputs.nixpkgs.legacyPackages.${system},
    extraModules ? [],
    ...
  }: let
    inherit (specialArgs) inputs paths;
  in
    inputs.home-manager.lib.homeManagerConfiguration {
      inherit pkgs;
      extraSpecialArgs = mkExtraSpecialArgs {inherit specialArgs;};
      modules = [(paths.store.mod or paths).home] ++ extraModules;
    };

  mkHomeConfigurations = {
    inputs,
    hosts,
    context,
    modulesOf,
  }:
    mapAttrs (name: host: let
      specs = mkUsers {
        inherit host inputs;
        modules = (modulesOf "nixos").homeModules;
        standalone = true;
      };
      names = attrNames specs;
      primary = let
        primaryName = host.users.primary.name or null;
      in
        assert withContext {
          name = "mkHomeConfigurations";
          context = "resolving the interactive user for host '${name}' (class = \"home-manager\")";
          assertion = primaryName != null && isIn primaryName names;
          message = "host.users.primary.name must be set to one of: ${concat ", " names}";
        }; primaryName;
    in
      inputs.home-manager.lib.homeManagerConfiguration {
        modules = [
          specs.${primary}
          {manual.manpages.enable = mkDefault false;}
          ({pkgs, ...}: {nix.package = mkDefault pkgs.nix;})
        ];
        pkgs = inputs.nixpkgs.legacyPackages.${host.system};
        extraSpecialArgs = mkExtraSpecialArgs (context // {inherit host;});
      })
    hosts;
in
  __exports.internal
  // {
    inherit __doc;
    __rootAliases = __exports.external;
  }

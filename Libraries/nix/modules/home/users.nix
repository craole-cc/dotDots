{__, ...}: let
  inherit (__.attrsets.access) attrByPath;
  inherit (__.strings.construction) splitString;
  inherit (__.attrsets.construction) optionalAttrs;
  inherit (__.attrsets.predicates) isDerivation;
  inherit (__.attrsets.transformation) mapAttrs;
  inherit (__.lists.aggregation) concatMap;
  inherit (__.lists.construction) optionals;
  inherit (__.lists.predicates) isIn;
  inherit (__.modules.core.users) homeUsers;
  inherit (__.modules.home.control) mkKeyboard;
  inherit (__.schema.fonts) mkFonts;
  inherit (__.modules.home.paths) mkSessionPaths;
  inherit (__.modules.home.programs) mkApps;
  inherit (__.modules.home.style) mkStyle;
  inherit (__.schema.construction) mkUI mkLocale mkApplications;

  __exports = {
    internal = {inherit mkUsers;};
    external = {
      mkHomeUsers = mkUsers;
    };
  };

  /**
  Build the attrset passed directly to `home-manager.users` (NixOS-embedded
  mode), or, when `standalone = true`, the per-user module list handed
  straight to `home-manager.lib.homeManagerConfiguration` (see `mkHomes` in
  `Libraries/nix/modules/construction.nix`).

  Every concern here - style, keyboard, locale, session paths, and the
  `imports` list of home-manager modules pulled in from flake inputs - is
  identical between the two modes and is not branched on `standalone`.
  Only two facts genuinely differ between a NixOS-embedded user and a
  standalone one, and those are the only places `standalone` is consulted:

  1. `home.stateVersion` - inside a NixOS eval this is borrowed from the
      parent system's `nixosConfig.system.stateVersion` (the special-arg
      `home-manager.nixosModules.home-manager` injects into each user
      submodule). Standalone home-manager has no parent NixOS config to
      borrow from, so it falls back to `host.stateVersion`.

  2. `home.username` / `home.homeDirectory` - inside a NixOS eval these are
      inferred from the matching `users.users.<name>` entry created by
      `Libraries/nix/modules/core/users.nix`'s `mkUsers` (unrelated function,
      same name, different module - core-level system users vs. this
      home-level per-user module builder). Standalone home-manager has no
      such entry to infer from, so both must be set explicitly.

  # Type
  ```
  mkUsers :: {
    host :: AttrSet,
    inputs :: AttrSet,
    modules :: AttrSet,
    tree :: AttrSet,
    standalone :: bool ? false,
  } -> AttrSet
  ```
  */
  mkUsers = {
    host,
    inputs,
    modules,
    paths ? host.paths or {},
    standalone ? false,
  }:
    mapAttrs (
      name: spec: {
        config,
        pkgs,
        ...
      } @ args: let
        nixosConfig = args.nixosConfig or null;
        user' = spec // {inherit name;};
        # TODO: Use toolkit
        inherit (pkgs.stdenv.hostPlatform) system;

        # Resolve interface first, then use that normalized protocol to resolve
        # protocol-specific application preferences. Leaf modules receive full
        # package and application lists; `user.applications` is the temporary
        # compatibility view for consumers still using named positions.
        enrichedInterface = mkUI {
          inherit host;
          user = user';
        };
        interfaceUser = user' // {interface = enrichedInterface;};
        enrichedApplications = mkApplications {
          inherit host;
          user = interfaceUser;
          selections = user'.packages;
        };

        user =
          interfaceUser
          // {
            inherit (enrichedApplications) packages;
            inherit (enrichedInterface) theme;
            applications = enrichedApplications.legacy.raw;
          };

        inputs' = mkApps {inherit inputs modules user;};

        extraPackageSet =
          pkgs
          // {
            fromStable =
              pkgs.fromStable or (import inputs.nixpkgs-stable {
                inherit system;
                config = {
                  allowUnfree = pkgs.config.allowUnfree or false;
                  allowBroken = pkgs.config.allowBroken or false;
                  allowUnsupportedSystem = pkgs.config.allowUnsupportedSystem or false;
                };
              });
          };

        extraPackages = map (packageName: let
          package = extraPackageSet.${packageName} or (attrByPath (splitString "." packageName) null extraPackageSet);
        in
          if isDerivation package
          then package
          else throw "users.${name}.packages.extra: unknown package '${packageName}'")
        (user.packages.extra or []);

        mkInput = name:
          optionalAttrs
          (inputs' ? ${name}.module)
          inputs'.${name};

        mkInputModules = names:
          concatMap (
            name:
              optionals ((mkInput name) != {})
              [inputs'.${name}.module]
          )
          names;

        dmsNiriEnabled = enrichedInterface.panels.active == "dux-shell";
        niriEnabled = (enrichedInterface.windowManager or null) == "niri";
      in {
        _module.args = {
          style = mkStyle {inherit host user;};
          inherit user;
          apps = enrichedApplications;
          keyboard = mkKeyboard {inherit host user;};
          locale = mkLocale {inherit host user;};
          paths = mkSessionPaths {inherit config host pkgs paths user;};
          fonts = mkFonts {inherit host user;};
          requires = app: isIn app (user.applications.allowed or []);
          # `inputs` is the canonical normalized flake-input contract.
          # Keep the per-user app/module selections separate so leaf modules
          # can reliably resolve inputs such as `vscode-insiders`.
          inherit inputs system;
          inherit mkInput mkInputModules;
          inputsForHome = inputs';
        };

        home =
          {
            packages = extraPackages;
            stateVersion =
              if standalone
              then (host.stateVersion or "26.05")
              else nixosConfig.system.stateVersion;
          }
          // optionalAttrs standalone {
            username = name;
            homeDirectory = "/home/${name}";
          };

        imports =
          mkInputModules [
            "caelestia"
            "catppuccin"
            "dms-shell"
            "dms-plugin-registry"
            "hermes-agent"
            "noctalia-shell"
            "nvf"
            "plasma"
            "zen-browser"
          ]
          ++ [(modules.niri.default or {})]
          ++ optionals (niriEnabled && dmsNiriEnabled) [(modules.dms-shell.niri or {})]
          ++ [paths.store.mod.home]
          ++ (user.imports or []);
      }
    ) (homeUsers host);
in
  __exports.internal // {__rootAliases = __exports.external;}

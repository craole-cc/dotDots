{
  __,
  __defaults,
  ...
}: let
  __doc = ''
    Input Modules Resolution

    Extracts and structures NixOS, Darwin, and Home Manager modules provided
    by flake inputs. It categorizes them so they can be easily injected into
    the system evaluation pipeline.
  '';

  __exports = {
    internal =
      {
        mkModules = mkInputModules;
        mkModule = mkInputModule;
        mkAll = mkInputModules;
        mkOne = mkInputModule;
        mkCore = mkCoreModules;
        mkHome = mkHomeModules;
        classified = modulesByClass;
      }
      // __exports.external;
    external = {
      inherit mkInputModules mkInputModule modulesByClass;
      mkCoreInputModules = mkCoreModules;
      mkHomeInputModules = mkHomeModules;
    };
  };

  inherit (__.sources.inputs) resolveInputs;
  inherit (__.filesystems.paths) normalizePath;
  inherit (__.attrsets.construction) genAttrs;
  inherit (__.content.emptiness) isEmpty;
  inherit (__.lists.construction) optionals;
  classes = ["nixos" "darwin" "home-manager"];

  /**
  Look up a module by name and variant from a modules attrset.

  # Type
  ```nix
  mkInputModule :: { name :: string, modules :: AttrSet?, variant :: string? } -> module
  ```
  */
  mkInputModule = {
    name,
    inputs ? {},
    modules ? {},
    variant ? "default",
  }: let
    mods =
      if isEmpty modules
      then inputs.home or (mkInputModules {}).home
      else modules.home or modules;
  in
    mods.${name}.${variant} or {};

  /**
  Return the list of core NixOS/Darwin modules for a host class.

  # Type
  ```nix
  mkCore :: { class :: "nixos" | "darwin" } -> [module]
  ```
  */
  mkCoreModules = {
    inputs,
    class ? "nixos",
  }:
    with inputs;
      (
        if class == "darwin"
        then [
          (age.darwinModules.default or {})
          (home-manager.darwinModules.home-manager or {})
          (stylix.darwinModules.stylix or {})
        ]
        else [
          (age.nixosModules.age or {})
          (catppuccin.nixosModules.default or {})
          (chaotic.nixosModules.default or {})
          (dux-shell.nixosModules.default or {})
          (dux-calendar.nixosModules.default or {})
          (dux-greeter.nixosModules.default or {})
          (dux-plugins.nixosModules.default or {})
          (home-manager.nixosModules.home-manager or {})
          (
            if llmhop ? nixosModules.default
            then let
              core = "${llmhop}/nix/modules/core.nix";
            in {
              imports = [
                llmhop.nixosModules.default
                ({
                    config,
                    lib,
                    pkgs,
                    ...
                  } @ args: let
                    module = import core args;
                  in
                    module // {meta = removeAttrs module.meta ["doc"];})
              ];
              # llmhop's internal guide lacks the heading IDs required by
              # nixos-render-docs. Keep its options, but omit that chapter.
              disabledModules = [core];
            }
            else {}
          )
          (niri.nixosModules.default or {})
          (stylix.nixosModules.stylix or {})
        ]
      )
      ++ optionals (class == "darwin") [
        {
          system = {
            checks.verifyNixPath = false;
            darwinVersionSuffix = ".${
              nix-darwin.shortRev or nix-darwin.dirtyShortRev or "dirty"
            }";
            darwinRevision = nix-darwin.rev or nix-darwin.dirtyRev or "dirty";
          };
        }
      ];

  /**
  Attrset of all home-manager modules provided by flake inputs.
  */
  mkHomeModules = {inputs ? __defaults.inputs}:
    with inputs; {
      dms-shell = dux-shell.homeModules or {};
      dsearch = dux-search.homeModules or {};
      dank-calendar = dux-calendar.homeModules or {};
      dux-files = dux-files.homeModules or {};
      dms-plugin-registry = dux-plugins.homeModules or {};
      niri = {
        default = niri.homeModules.default or {};
        stylix = niri.homeModules.stylix or {};
      };
      hermes-agent = hermes-agent.homeManagerModules or {};
      noctalia-shell = noctalia-shell.homeModules or {};
      caelestia = caelestia.homeManagerModules or {};
      catppuccin = catppuccin.homeModules or {};
      nvf = nvf.homeManagerModules or {};
      plasma.default = plasma.homeModules.plasma-manager or {};
      zen-browser = let
        default = zen-browser.homeModules.default or {};
        twilight = zen-browser.homeModules.twilight or default;
        beta = zen-browser.homeModules.beta or default;
      in {inherit default beta twilight;};
    };

  /**
  Build the full module attrset for a host.
  Aliased as mkInputModules externally and mkModules internally

  # Type
  ```nix
  mkAll :: { class :: "nixos" | "darwin" } -> { all, base, core, home, path, ... }
  ```
  */
  mkInputModules = {
    inputs ? {},
    class ? "nixos",
    ...
  }: let
    resolved = {
      inherit class;

      inputs = resolveInputs inputs;
      # if inputs ? nixpkgs && inputs ? _raw
      # then inputs
      # else resolveInputs {};
    };

    aliased = {
      path = normalizePath [resolved.inputs.nixpkgs "nixos" "modules"];
      base = import (normalizePath [aliased "module-list.nix"]);
      core = mkCoreModules {inherit (resolved) class inputs;};
      home = mkHomeModules {inherit (resolved) inputs;};
    };

    standard = with aliased; {
      baseModules = base;
      coreModules = core;
      homeModules = home;
      modulesPath = path;
    };
  in
    standard // {inherit aliased;};

  modulesByClass = inputs:
    genAttrs classes (class: mkInputModules {inherit class inputs;});
in
  __exports.internal
  // {
    inherit __doc;
    __rootAliases = __exports.external;
  }

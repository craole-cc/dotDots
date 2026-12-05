{
  settings,
  lib,
  names,
  paths,
  ...
} @ args: let
  inherit (lib.fixedPoints) makeExtensible;
  inherit (lib.attrsets) optionalAttrs recursiveUpdate;
  inherit (settings) allowAliases allowTests exclusions;
  defaults = args // (args.defaults or {});

  handleCollisions = import ./collisions.nix {
    inherit lib;
    inherit (settings) collisionStrategy;
  };

  assembleLibrary = library:
    (
      import ./assemble.nix
      {inherit handleCollisions lib library paths allowAliases;}
    )
    // {seed = extra: import ./. (recursiveUpdate args extra);};

  extended = assembleLibrary (
    makeExtensible (self: let
      safe = handleCollisions {
        msg = "Custom library has collisions with nixpkgs lib";
        overrides = self;
      };

      env = let
        extraArgs = {
          inherit safe;
          _ = self;
          __ = self;
          inherit self;
          library = names.lib;
          name = names.lib;
          __defaults = defaults;
          _defaults = defaults;
          _default = defaults;
          src = args.paths.repo.src.store;
          projectPath = args.paths.repo.src.store;
          projectHome = args.paths.repo.src.local;
        };
      in
        args // extraArgs;

      scan = import ./scan.nix {
        inherit env paths lib allowTests exclusions;
      };

      resolved = scan paths.repo.lib.default.store [];
    in
      resolved.modules // {__rootAliases = resolved.rootAliases;})
  );

  inherit (extended.sources.packages) mkPackages;
  inherit (extended.sources.inputs) resolveInputs;

  assembled = let
    inputs = (resolveInputs (args.inputs or {}))._all;
  in
    {${names.lib} = extended;}
    // optionalAttrs (args ? inputs) {
      home-manager = optionalAttrs (inputs ? home-manager.lib.hm) (
        inputs.home-manager.lib.hm
        // (removeAttrs inputs.home-manager.lib ["hm"])
      );
      treefmt = inputs.treefmt.lib or {};
    };
  libraries = assembled // {default = extended;};
in
  mkPackages (args // {inherit libraries;})

{
  extraModules ? [],
  extraArgs ? {},
  lib,
  paths,
  inputs,
  input ? null,
  pkgs,
  system ? pkgs.stdenv.hostPlatform.system,
  ...
}: let
  inherit (lib.attrsets.aggregation) recursiveUpdate;
  inherit (lib.attrsets.construction) optionalAttrs;
  inherit (lib.modules.evaluation) evalModules;

  # Resolve Pi input: prefer `piia`, then `pi`
  pin =
    if input != null
    then input
    else (inputs.piia or inputs.pi or null);

  args =
    recursiveUpdate
    {inherit pkgs lib paths system;}
    (optionalAttrs (pin != null) {pi = {input = pin;};})
    // extraArgs;

  evaluated = let
    eval = evalModules {
      modules = [paths.modules.default] ++ extraModules;
      specialArgs = args;
    };
    config = eval.config.programs.pi;
    options = eval.options.programs.pi;
  in {
    inherit config options;
    args = args.pi // {inherit config options;};
  };

  package = evaluated.config.finalPackage.overrideAttrs (old: {
    passthru = (old.passthru or {}) // evaluated.args;
  });
in
  if pin != null
  then {pi = evaluated.args // {inherit package;};}
  else
    throw ''
      packages.piia: no Pi flake input found under `inputs.piia` or `inputs.pi`.
      Add one of them to your flake inputs, or set `programs.pi.package` explicitly.
    ''

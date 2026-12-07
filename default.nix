{
  stores ? {
    src = ./.;
    lib = ./Libraries/nix;
    api = ./API/nix;
  },
  ...
} @ args: let
  defaults = {
    inherit stores;
    # TODO:  Is it still being used? Why is this still being used? I'm pretty sure I updated Libraries/sources/inputs.nix so this could be removed.
    inputs = {
      config = {
        allowUnfree = true;
        allowBroken = false;
      };
      home.exclude = {
        packages = []; # never collected
        flatten = ["helix" "niri"]; # in fromInputs, but don't replace pkgs.<name>
      };
    };
    configurations.enable = true;
    utilities.enable = true;
  };
in
  import stores.lib (args // {defaults = (args.defaults or {}) // defaults;})

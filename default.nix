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
      core = {
        attrs = "legacyPackages";
        names = ["nixpkgs" "nixpkgs-stable" "nixpkgs-unstable"];
      };
      home = {
        attrs = "packages";
        names = [
          "age"
          "buuf-icons"
          "caelestia"
          "catppuccin"
          "codex-plugins"
          "codex-skills"
          "codex"
          "dank-material-shell"
          "dms-plugin-registry"
          "fresh-editor"
          "helix"
          "hermes-agent"
          "home-manager"
          "llm-agents"
          "niri-float-sticky"
          "noctalia-shell"
          "nvf"
          "pi"
          "plasma"
          "quickshell"
          "treefmt"
          "typix"
          "vscode-insiders"
          "warp-terminal"
          "zen-browser"
        ];
      };
    };
    configurations.enable = true;
    utilities.enable = true;
  };
in
  import stores.lib (args // {defaults = (args.defaults or {}) // defaults;})

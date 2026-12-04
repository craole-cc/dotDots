{
  description = "dotDots Flake Configuration";

  outputs = {self, ...} @ inputs: let
    nixpkgsTag = "nixPackages";
    lib = import ./. {
      inherit nixpkgsTag inputs self;
      inherit (inputs.${nixpkgsTag}) lib;
    };
  in
    lib.libraries.default.modules.construction.mkFlake
    lib {
      configurations.enable = true;
      utilities.enable = true;
    };

  inputs = {
    nixPackages.url = "nixpkgs/nixos-unstable";
    nixPackagesUnstable.url = "nixpkgs/nixos-unstable";
    nixPackagesStable.url = "nixpkgs/nixos-25.11";

    nixHomeManager = {
      repo = "home-manager";
      owner = "nix-community";
      type = "github";
      inputs.nixpkgs.follows = "nixPackages";
    };

    nixDarwin = {
      repo = "nix-darwin";
      owner = "LnL7";
      type = "github";
      inputs.nixpkgs.follows = "nixPackages";
    };

    nixChaotic = {
      ref = "nyxpkgs-unstable";
      repo = "nyx";
      owner = "chaotic-cx";
      type = "github";
      inputs.nixpkgs.follows = "nixPackages";
    };

    nixIndex = {
      repo = "nix-index-database";
      owner = "nix-community";
      type = "github";
      inputs.nixpkgs.follows = "nixPackages";
    };

    wmNiri = {
      # repo = "niri-flake";
      # owner = "sodiboo";
      # type = "github";
      url = "git+https://codeberg.org/BANanaD3V/niri-nix";
      inputs.nixpkgs.follows = "nixPackages";
    };

    wmNiriFloatSticky = {
      ref = "v0.0.9";
      repo = "niri-float-sticky";
      owner = "probeldev";
      type = "github";
      inputs.nixpkgs.follows = "nixPackages";
    };

    browserZen = {
      repo = "zen-browser-flake";
      owner = "0xc000022070";
      type = "github";
      inputs = {
        nixpkgs.follows = "nixPackages";
        home-manager.follows = "nixHomeManager";
      };
    };

    # editorAffinity = {
    #   repo = "affinity-nix";
    #   owner = "mrshmllow";
    #   type = "github";
    #   inputs.nixpkgs.follows = "nixPackages";
    # };

    # editorHelix = {
    #   repo = "helix";
    #   owner = "helix-editor";
    #   type = "github";
    #   inputs.nixpkgs.follows = "nixPackages";
    # };

    # editorFresh = {
    #   repo = "fresh";
    #   owner = "sinelaw";
    #   type = "github";
    #   inputs.nixpkgs.follows = "nixPackages";
    # };

    # editorNeovim = {
    #   repo = "nvf";
    #   owner = "notashelf";
    #   type = "github";
    #   inputs.nixpkgs.follows = "nixPackages";
    # };

    editorTypix = {
      repo = "typix";
      owner = "loqusion";
      type = "github";
      inputs.nixpkgs.follows = "nixPackages";
    };

    editorVSCode = {
      repo = "vscode-insiders-nix";
      owner = "auguwu";
      type = "github";
      inputs.nixpkgs.follows = "nixPackages";
    };

    editorVSCodeExtensions = {
      repo = "nix-vscode-extensions";
      owner = "nix-community";
      type = "github";
      inputs.nixpkgs.follows = "nixPackages";
    };
    secretsManager = {
      repo = "agenix";
      owner = "ryantm";
      type = "github";
      inputs.nixpkgs.follows = "nixPackages";
    };
    treeFormatter = {
      repo = "treefmt-nix";
      owner = "numtide";
      type = "github";
      inputs.nixpkgs.follows = "nixPackages";
    };

    # shellDankMaterial = {
    #   # ref = "stable";
    #   repo = "DankMaterialShell";
    #   owner = "AvengeMedia";
    #   type = "github";
    #   inputs.nixpkgs.follows = "nixPackages";
    # };

    greeterDankMaterial = {
      repo = "dank-greeter";
      owner = "AvengeMedia";
      type = "github";
      inputs.nixpkgs.follows = "nixPackages";
    };

    # shellDankMaterialPlugins = {
    #   repo = "dms-plugin-registry";
    #   owner = "AvengeMedia";
    #   type = "github";
    #   inputs.nixpkgs.follows = "nixPackages";
    # };

    shellDUX = {
      ref = "stable";
      repo = "dux-shell";
      owner = "duxlabs-dev";
      type = "github";
      inputs.nixpkgs.follows = "nixPackages";
    };
    shellDUXCalendar = {
      repo = "dux-calendar";
      owner = "duxlabs-dev";
      type = "github";
      inputs.nixpkgs.follows = "nixPackages";
    };
    shellDUXFiles = {
      repo = "dux-files";
      owner = "duxlabs-dev";
      type = "github";
      inputs.nixpkgs.follows = "nixPackages";
    };
    shellDUXGop = {
      repo = "dux-gop";
      owner = "duxlabs-dev";
      type = "github";
      inputs.nixpkgs.follows = "nixPackages";
    };
    shellDUXGreeter = {
      repo = "dux-greeter";
      owner = "duxlabs-dev";
      type = "github";
      inputs.nixpkgs.follows = "nixPackages";
    };
    shellDUXSearch = {
      repo = "dux-search";
      owner = "duxlabs-dev";
      type = "github";
      inputs.nixpkgs.follows = "nixPackages";
    };
    shellDUXPlugins = {
      repo = "dux-plugin-registry";
      owner = "duxlabs-dev";
      type = "github";
      inputs.nixpkgs.follows = "nixPackages";
    };

    # shellCaelestia = {
    #   repo = "shell";
    #   owner = "caelestia-dots";
    #   type = "github";
    #   inputs = {
    #     #> Follows stable to avoid broken app2unit 1.0.3 in nixpkgs-unstable.
    #     #> app2unit fixupPhase looks for 'A2U__TERMINAL_HANDLER=xdg-terminal-exec'
    #     #> which no longer exists in the binary post upstream source changes.
    #     #> Revisit when unstable's app2unit derivation is fixed.
    #     nixpkgs.follows = "nixPackagesStable";
    #   };
    # };

    # shellNoctalia = {
    #   repo = "noctalia-shell";
    #   owner = "noctalia-dev";
    #   type = "github";
    #   inputs.nixpkgs.follows = "nixPackages";
    # };

    # shellPlasma = {
    #   repo = "plasma-manager";
    #   owner = "pjones";
    #   type = "github";
    #   inputs = {
    #     nixpkgs.follows = "nixPackages";
    #     home-manager.follows = "nixHomeManager";
    #   };
    # };

    shellQuick = {
      repo = "quickshell";
      owner = "outfoxxed";
      type = "github";
      inputs.nixpkgs.follows = "nixPackages";
    };

    styleManager = {
      repo = "stylix";
      owner = "nix-community";
      type = "github";
      inputs.nixpkgs.follows = "nixPackages";
    };

    styleCatppuccin = {
      repo = "nix";
      owner = "catppuccin";
      type = "github";
      inputs.nixpkgs.follows = "nixPackages";
    };

    buufIcons = {
      owner = "alfathmuqoddas";
      repo = "buuf-nestort";
      type = "github";
      flake = false;
    };

    #~@ AI
    ai = {
      repo = "llm-agents.nix";
      owner = "numtide";
      type = "github";
    };
    hermes = {
      repo = "hermes-agent";
      owner = "NousResearch";
      type = "github";
    };
    codex = {
      repo = "codex-cli-nix";
      owner = "sadjow";
      type = "github";
    };
    # openai-codex = {
    #   repo = "codex";
    #   owner = "openai";
    #   type = "github";
    #   inputs.nixpkgs.follows = "nixPackages";
    # };
    codex-plugins = {
      repo = "plugins";
      owner = "openai";
      type = "github";
      flake = false;
    };
    codex-skills = {
      repo = "skills";
      owner = "openai";
      type = "github";
      flake = false;
    };

    llmhop = {
      repo = "llmhop";
      owner = "mirkolenz";
      type = "github";
      inputs.nixpkgs.follows = "nixPackages";
    };

    rustOverlay = {
      repo = "rust-overlay";
      owner = "oxalica";
      type = "github";
      inputs.nixpkgs.follows = "nixPackages";
    };

    terminalWarp = {
      repo = "warp-preview-flake";
      owner = "jordangarrison";
      type = "github";
      inputs.nixpkgs.follows = "nixPackages";
    };
  };

  # nixConfig = {
  #   extra-substituters = ["https://cache.numtide.com"];
  #   extra-trusted-public-keys = [
  #     "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
  #   ];
  # };
}

/*
(lib.inputs.nixpkgs.lib.nixosSystem {system = "x86_64-linux"; modules = [lib.inputs.nixpkgs.outputs.nixosModules.default {fileSystems."/" = {device = "/dev/null"; fsType = "ext4";};} ];}).config.system.build.toplevel.drvPath
*/

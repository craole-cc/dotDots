{
  description = "dotDots Flake Configuration";

  outputs = {self, ...} @ inputs: let
    inputMap = {
      nixpkgs = "nixPackagesUnstable";
      home-manager = "nixHomeManager";
      treefmt = "treeFormatter";
    };
    lib = import ./. {inherit inputMap inputs;};
    configurations.enable = true;
    utilities.enable = true;
  in
    lib.libraries.default.modules.construction.mkFlake
    lib {inherit configurations utilities;};

  inputs = {
    nixPackagesUnstable.url = "nixpkgs/nixos-unstable";
    nixPackagesStable.url = "nixpkgs/nixos-25.11";

    nixHomeManager = {
      repo = "home-manager";
      owner = "nix-community";
      type = "github";
      inputs.nixpkgs.follows = "nixPackagesUnstable";
    };

    nixDarwin = {
      repo = "nix-darwin";
      owner = "LnL7";
      type = "github";
      inputs.nixpkgs.follows = "nixPackagesUnstable";
    };

    nixChaotic = {
      ref = "nyxpkgs-unstable";
      repo = "nyx";
      owner = "chaotic-cx";
      type = "github";
      inputs.nixpkgs.follows = "nixPackagesUnstable";
    };

    nixIndex = {
      repo = "nix-index-database";
      owner = "nix-community";
      type = "github";
      inputs.nixpkgs.follows = "nixPackagesUnstable";
    };

    wmNiri = {
      # repo = "niri-flake";
      # owner = "sodiboo";
      # type = "github";
      url = "git+https://codeberg.org/BANanaD3V/niri-nix";
      inputs.nixpkgs.follows = "nixPackagesUnstable";
    };

    wmNiriFloatSticky = {
      ref = "v0.0.9";
      repo = "niri-float-sticky";
      owner = "probeldev";
      type = "github";
      inputs.nixpkgs.follows = "nixPackagesUnstable";
    };

    browserZen = {
      repo = "zen-browser-flake";
      owner = "0xc000022070";
      type = "github";
      inputs = {
        nixpkgs.follows = "nixPackagesUnstable";
        home-manager.follows = "nixHomeManager";
      };
    };

    # editorAffinity = {
    #   repo = "affinity-nix";
    #   owner = "mrshmllow";
    #   type = "github";
    #   inputs.nixpkgs.follows ="nixPackagesUnstable";
    # };

    # editorHelix = {
    #   repo = "helix";
    #   owner = "helix-editor";
    #   type = "github";
    #   inputs.nixpkgs.follows ="nixPackagesUnstable";
    # };

    # editorFresh = {
    #   repo = "fresh";
    #   owner = "sinelaw";
    #   type = "github";
    #   inputs.nixpkgs.follows ="nixPackagesUnstable";
    # };

    # editorNeovim = {
    #   repo = "nvf";
    #   owner = "notashelf";
    #   type = "github";
    #   inputs.nixpkgs.follows ="nixPackagesUnstable";
    # };

    editorTypix = {
      repo = "typix";
      owner = "loqusion";
      type = "github";
      inputs.nixpkgs.follows = "nixPackagesUnstable";
    };

    editorVSCode = {
      repo = "vscode-insiders-nix";
      owner = "auguwu";
      type = "github";
      inputs.nixpkgs.follows = "nixPackagesUnstable";
    };

    editorVSCodeExtensions = {
      repo = "nix-vscode-extensions";
      owner = "nix-community";
      type = "github";
      inputs.nixpkgs.follows = "nixPackagesUnstable";
    };
    secretsManager = {
      repo = "agenix";
      owner = "ryantm";
      type = "github";
      inputs.nixpkgs.follows = "nixPackagesUnstable";
    };
    treeFormatter = {
      repo = "treefmt-nix";
      owner = "numtide";
      type = "github";
      inputs.nixpkgs.follows = "nixPackagesUnstable";
    };

    # shellDankMaterial = {
    #   # ref = "stable";
    #   repo = "DankMaterialShell";
    #   owner = "AvengeMedia";
    #   type = "github";
    #   inputs.nixpkgs.follows ="nixPackagesUnstable";
    # };

    greeterDankMaterial = {
      repo = "dank-greeter";
      owner = "AvengeMedia";
      type = "github";
      inputs.nixpkgs.follows = "nixPackagesUnstable";
    };

    # shellDankMaterialPlugins = {
    #   repo = "dms-plugin-registry";
    #   owner = "AvengeMedia";
    #   type = "github";
    #   inputs.nixpkgs.follows ="nixPackagesUnstable";
    # };

    shellDUX = {
      ref = "stable";
      repo = "dux-shell";
      owner = "duxlabs-dev";
      type = "github";
      inputs.nixpkgs.follows = "nixPackagesUnstable";
    };
    shellDUXCalendar = {
      repo = "dux-calendar";
      owner = "duxlabs-dev";
      type = "github";
      inputs.nixpkgs.follows = "nixPackagesUnstable";
    };
    shellDUXFiles = {
      repo = "dux-files";
      owner = "duxlabs-dev";
      type = "github";
      inputs.nixpkgs.follows = "nixPackagesUnstable";
    };
    shellDUXGop = {
      repo = "dux-gop";
      owner = "duxlabs-dev";
      type = "github";
      inputs.nixpkgs.follows = "nixPackagesUnstable";
    };
    shellDUXGreeter = {
      repo = "dux-greeter";
      owner = "duxlabs-dev";
      type = "github";
      inputs.nixpkgs.follows = "nixPackagesUnstable";
    };
    shellDUXSearch = {
      repo = "dux-search";
      owner = "duxlabs-dev";
      type = "github";
      inputs.nixpkgs.follows = "nixPackagesUnstable";
    };
    shellDUXPlugins = {
      repo = "dux-plugin-registry";
      owner = "duxlabs-dev";
      type = "github";
      inputs.nixpkgs.follows = "nixPackagesUnstable";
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
    #   inputs.nixpkgs.follows ="nixPackagesUnstable";
    # };

    # shellPlasma = {
    #   repo = "plasma-manager";
    #   owner = "pjones";
    #   type = "github";
    #   inputs = {
    #     nixpkgs.follows ="nixPackagesUnstable";
    #     home-manager.follows = "nixHomeManager";
    #   };
    # };

    shellQuick = {
      repo = "quickshell";
      owner = "outfoxxed";
      type = "github";
      inputs.nixpkgs.follows = "nixPackagesUnstable";
    };

    styleManager = {
      repo = "stylix";
      owner = "nix-community";
      type = "github";
      inputs.nixpkgs.follows = "nixPackagesUnstable";
    };

    styleCatppuccin = {
      repo = "nix";
      owner = "catppuccin";
      type = "github";
      inputs.nixpkgs.follows = "nixPackagesUnstable";
    };

    buufIcons = {
      owner = "alfathmuqoddas";
      repo = "buuf-nestort";
      type = "github";
      flake = false;
    };

    #~@ AI
    antigravity = {
      repo = "antigravity-nix";
      owner = "jacopone";
      type = "github";
    };
    ai = {
      repo = "llm-agents.nix";
      owner = "numtide";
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
    #   inputs.nixpkgs.follows ="nixPackagesUnstable";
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
    hermes = {
      rev = "83b889e7d45edebd7470ea4847a4edacef946a7b";
      repo = "hermes-agent";
      owner = "NousResearch";
      type = "github";
    };
    llmhop = {
      repo = "llmhop";
      owner = "mirkolenz";
      type = "github";
      inputs.nixpkgs.follows = "nixPackagesUnstable";
    };
    openbot = {
      repo = "openbot";
      owner = "nightly-labs";
      type = "github";
      # inputs.nixpkgs.follows = "nixPackagesUnstable";
    };
    pi = {
      ref = "stable";
      repo = "pi";
      owner = "earendil-works";
      type = "github";
      # inputs.nixpkgs.follows = "nixPackagesUnstable";
    };

    rustOverlay = {
      repo = "rust-overlay";
      owner = "oxalica";
      type = "github";
      inputs.nixpkgs.follows = "nixPackagesUnstable";
    };

    terminalWarp = {
      repo = "warp-preview-flake";
      owner = "jordangarrison";
      type = "github";
      inputs.nixpkgs.follows = "nixPackagesUnstable";
    };
  };

  # nixConfig = {
  #   extra-substituters = ["https://cache.numtide.com"];
  #   extra-trusted-public-keys = [
  #     "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
  #   ];
  # };
}

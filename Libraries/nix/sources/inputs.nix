{__, ...}: let
  meta = let
    doc = ''
      Input Source Resolution

      Parses the raw flake to extract, normalize, and categorize its inputs.
      It maps arbitrarily named external flake inputs to a canonical internal
      format to ensure downstream derivations are predictable.

      Also provides lock file predicates for querying persisted input metadata
      purely, without evaluating the flake.
    '';

    exports = let
      internal = {
        inherit mkInputs mkCaches mkSource mkLibs mkLib;
        normalize = mkInputs;
        resolve = mkInputs;
      };
      external = {
        mkFlakeInputs = mkInputs;
        mkFlakeLibraries = mkLibs;
        mkFlakeLibs = mkLibs;
        mkFlakeLib = mkLib;
        mkFlakeInputSource = mkSource;
        mkFlakeCaches = mkCaches;
      };
    in {inherit internal external;};
  in {inherit doc exports;};

  inherit (__.attrsets.access) attrNames attrValues catAttrs;
  inherit (__.attrsets.aggregation) intersectAttrs;
  inherit (__.attrsets.construction) listToAttrs optionalAttrs;
  inherit (__.attrsets.predicates) hasAttr;
  inherit (__.attrsets.resolution) byPaths;
  inherit (__.attrsets.transformation) filterAttrs mapAttrs;
  inherit (__.content.emptiness) isNotEmpty;
  inherit (__.debug.assertions) withContext;
  inherit (__.lists.construction) optional;
  inherit (__.sources.predicates) lockFileHas;
  inherit (__.strings.predicates) hasInfix;
  inherit (__.strings.transformation) toLowerCase;
  inherit (__.types.predicates) isAttrs isPath isString;

  registry = {
    core = {
      nixpkgs = {
        names = [
          "nixpkgs"
          "nixPackages"
          "nixosPackages"
        ];
        lib = input: input.lib or {};
      };

      nixpkgs-stable = {
        names = [
          "nixPackagesStable"
          "nixosPackagesStable"
          "stableNixpkgs"
          "nixpkgsStable"
          "nixpkgs-stable"
          "nixpkgs_24_05"
          "nixpkgs_24_11"
          "nixpkgs_25_05"
          "nixpkgs_25_11"
          "nixpkgs-24.05"
          "nixpkgs-24.11"
          "nixpkgs-25.05"
          "nixpkgs-25.11"
        ];
        lib = input: input.lib or {};
      };

      nixpkgs-unstable = {
        names = [
          "nixPackagesUnstable"
          "nixosPackagesUnstable"
          "unstableNixpkgs"
          "nixpkgsUnstable"
          "nixpkgs-beta"
          "betaNix"
          "nixpkgs-unstable"
        ];
        lib = input: input.lib or {};
      };
    };

    home = {
      nix-darwin = {
        names = [
          "darwin"
          "nixDarwin"
          "darwinNix"
          "nix-darwin"
        ];
      };
      niri = {
        names = [
          "wmNiri"
          "niri-flake"
          "niri-nix"
          "niri"
        ];
        cache = {
          sub = "https://niri-nix.cachix.org";
          key = "niri-nix.cachix.org-1:SvFtqpDcf7Sm1SMJdby1/+Y+6f3Yt3/3PMcSTKPJNJ0=";
          when = {path ? null, ...}:
            lockFileHas {
              inherit path;
              field = "url";
              value = "https://codeberg.org/BANanaD3V/niri-nix";
            };
        };
      };

      niri-float-sticky = {
        names = [
          "wmNiriFloatSticky"
          "wmNiriFloat"
          "wmNiriSticky"
          "niriFloatSticky"
          "niri-float-sticky"
        ];
      };

      home-manager = {
        names = [
          "nixHomeManager"
          "nixosHome"
          "nixHome"
          "homeManager"
          "home"
          "home-manager"
        ];

        lib = input:
          optionalAttrs (input ? lib.hm)
          (input.lib.hm // input.lib);
      };

      age = {
        names = [
          "secretsManager"
          "secretManager"
          "age"
          "agenix"
        ];
      };

      buuf-icons = {
        names = [
          "buuf-nestort"
          "buufIcons"
          "buuf"
          "buuf-icons"
        ];
      };

      catppuccin = {
        names = [
          "styleCatppuccin"
          "catppuccinStyle"
          "catppuccin"
        ];
      };

      chaotic = {
        names = [
          "nixChaotic"
          "kernelChaotic"
          "chaoticKernel"
          "chaoticNyx"
          "chaotic"
        ];
        cache = {
          sub = "https://nyx-cache.chaotic.cx/";
          key = "nyx-cache.chaotic.cx:dJxTrgMC3V3cFfyIiBQDQorG6k1LsqurH/srpMSq7qk=";
          when = {
            kernel ? null,
            pkgs,
            ...
          }:
            kernel != null && (hasInfix "cachyos" kernel || hasAttr kernel pkgs);
        };
      };

      caelestia = {
        names = [
          "shellCaelestia"
          "caelestiaShell"
          "caelestia-shell"
          "caelestia"
        ];
      };

      codex = {
        names = [
          "codex-community"
          "openai-codex"
          "codex-cli"
          "codex"
        ];
      };
      codex-plugins = {
        names = [
          "codex-plugins"
          "openai-plugins"
        ];
      };
      codex-skills = {
        names = [
          "codex-skills"
          "openai-skills"
        ];
      };

      dux-shell = {
        names = [
          "shellDUX"
          "shellDankMaterial"
          "dankMaterialShell"
          "shellDank"
          "dank-material"
          "dank-material-shell"
          "dank"
          "dms"
          "dux"
          "dux-shell"
          "dms-shell"
        ];
      };
      dux-calendar = {
        names = [
          "shellDUXCalendar"
          "calendarDankMaterial"
          "dank-material-calendar"
          "dms-calendar"
          "dank-calendar"
          "dux-calendar"
        ];
      };
      dux-files = {
        names = [
          "shellDUXFiles"
          "filesDankMaterial"
          "dank-material-files"
          "dms-files"
          "dank-files"
          "dux-files"
        ];
      };
      dux-gop = {
        names = [
          "shellDUXGop"
          "gopDankMaterial"
          "dank-material-gop"
          "dms-gop"
          "dank-gop"
          "dgop"
          "dux-gop"
        ];
      };
      dux-greeter = {
        names = [
          "shellDUXGreeter"
          "greeterDankMaterial"
          "dank-material-greeter"
          "dms-greeter"
          "dank-greeter"
          "dux-greeter"
        ];
      };
      dux-search = {
        names = [
          "shellDUXSearch"
          "searchDankMaterial"
          "dank-material-search"
          "dms-search"
          "dank-search"
          "dux-search"
        ];
      };
      dux-plugins = {
        names = [
          "shellDUXPlugins"
          "shellDankMaterialPlugins"
          "dankMaterialShellPlugins"
          "shellDankPlugins"
          "dankMaterialPlugins"
          "dank-plugins"
          "dank-plugin-registry"
          "dms-plugins"
          "dmsp"
          "dux-plugins"
          "dms-plugin-registry"
        ];
      };

      fresh-editor = {
        names = [
          "fresh"
          "freshEditor"
          "editorFresh"
          "fresh-editor"
        ];
      };

      helix = {
        names = [
          "helix-editor"
          "helixEditor"
          "editorHelix"
          "editorHX"
          "hx"
          "helix"
        ];
      };

      llm-agents = {
        names = [
          "ai"
          "aiAgents"
          "ai-agents"
          "llm"
          "llmAgents"
          "llm-agents"
        ];
      };

      llmhop = {
        names = [
          "ollama"
          "sglang"
          "llmhop"
        ];
      };

      hermes-agent = {
        names = [
          "hermes"
          "hermes-agent"
          "nous"
        ];
      };

      noctalia-shell = {
        names = [
          "shellNoctalia"
          "noctaliaShell"
          "noctalia-dev"
          "noctalia"
          "noctalia-shell"
        ];
      };

      nvf = {
        names = [
          "editorNeovim"
          "neovim"
          "nvim"
          "neovimFlake"
          "neoVim"
          "nvf"
        ];
      };

      pi = {
        names = [
          "piAgent"
          "pi-agent"
          "piCodingAgent"
          "pi-coding-agent"
          "pi-mono"
          "pi"
        ];
      };

      plasma = {
        names = [
          "shellPlasma"
          "plasma-manager"
          "plasmaManager"
          "kde"
          "plasma"
        ];
      };

      quickshell = {
        names = [
          "shellQuick"
          "quickShell"
          "qtshell"
          "qmlshell"
          "quick"
          "quickshell"
        ];
      };

      rust-overlay = {
        names = [
          "rustOverlay"
          "rust-overlay"
          "oxalica"
        ];
      };

      stylix = {
        names = [
          "nixStyle"
          "styleManager"
          "stylix"
        ];
      };

      treefmt = {
        names = [
          "treeFormatter"
          "treefmtNix"
          "fmtree"
          "treefmt-nix"
          "treefmt"
        ];
        lib = input: optionalAttrs (input ? lib) input.lib;
      };

      typix = {
        names = [
          "docTypix"
          "editorTypix"
          "typst"
          "typ"
          "typix"
        ];
      };

      vscode-insiders = {
        names = [
          "vscode"
          "vscodeInsiders"
          "vsCode"
          "vsCodeInsiders"
          "code"
          "code-insiders"
          "vsc"
          "editorVSCode"
          "editorVscode"
          "editorVscodeInsiders"
          "vscode-insiders-nix"
          "vscode-insiders"
        ];
      };

      nix-vscode-extensions = {
        names = [
          "editorVSCodeExtensions"
          "editorVSCodeMarketplace"
          "editorVscodeMarketplace"
          "vscodeMarketplace"
          "vscode-marketplace"
          "vscodeExtensions"
          "vscode-extensions"
          "nix-vscode-extensions"
        ];
      };

      warp-terminal = {
        names = [
          "warp"
          "warp-preview"
          "warpPreview"
          "terminalWarp"
          "warp-terminal-experimental"
          "warpTerm"
          "warpTerminal"
          "warp-terminal"
        ];
      };

      zen-browser = {
        names = [
          "browserZen"
          "firefoxZen"
          "zen"
          "zenBrowser"
          "zenFirefox"
          "twilight"
          "zen-browser"
        ];
      };
    };

    caches = {
      numtide = {
        sub = "https://cache.numtide.com";
        key = "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g=";
        when = {path ? null, ...}:
          lockFileHas {
            inherit path;
            field = "owner";
            value = "numtide";
          };
      };
    };
  };

  mkCaches = normalized:
    (mapAttrs (_: spec: spec.cache) (
      filterAttrs
      (
        name: spec:
          spec ? cache
          && isNotEmpty (normalized.${name} or null)
      )
      registry.home
    ))
    // registry.caches;

  mkLibs = inputs:
    mapAttrs
    (name: spec: spec.lib inputs.${name})
    (
      filterAttrs
      (
        name: spec:
          (spec ? lib)
          && (isNotEmpty (inputs.${name} or null))
      )
      (registry.core // registry.home)
    );

  mkLib = value: let
    isNixLib = target:
      isAttrs target
      && target ? trivial.id
      && target ? attrsets.attrNames
      && target ? lists.foldl'
      && target ? strings.concatStringsSep
      && target ? fixedPoints.fix;

    # `lib` is only an override when the value is args-shaped. A raw inputs
    # attrset or a normalized result never supplies one.
    override =
      if isAttrs value && (value ? inputs || value ? flake)
      then value.lib or null
      else null;

    libs = mkLibs (mkInputs (value.inputs or value));

    base =
      if isNixLib override
      then override
      else if isNixLib (libs.nixpkgs or {})
      then libs.nixpkgs
      else
        throw (
          withContext {
            name = "mkLib";
            context = "resolving the base nixpkgs lib";
            assertion = false;
            message = "no valid Nix lib found: tried the `lib` override and `nixpkgs.lib` from the resolved inputs. A valid lib must expose `trivial.id`, `attrsets.attrNames`, `lists.foldl'`, `strings.concatStringsSep` and `fixedPoints.fix`.";
          }
        );
  in
    base // removeAttrs libs (attrNames registry.core);

  /**
  Builds the registry source configuration attribute for a given input.

  Darwin modules expect `source`; NixOS expects `flake.source`. Returns
  an empty set if no source is provided to prevent evaluation errors.

  # Type
  ```nix
  mkSource:: { host? :: AttrSet, input? :: any } -> AttrSet

  # Examples
  mkSource{ host = { class = "darwin"; }; input = inputs.nixpkgs; }
  => { source = <nixpkgs-store-path>; }

  mkSource{ input = inputs.home-manager; }
  => { flake = { source = <home-manager-store-path>; }; }
  */
  mkSource = {
    host ? {},
    input ? null,
    ...
  }:
    optionalAttrs (isNotEmpty input) (
      if (host.class or "nixos") == "darwin"
      then {source = input;}
      else {flake.source = input;}
    );

  differentRev = left: right:
    (isNotEmpty left && isNotEmpty right)
    && ((left.rev or left.outPath or null) != (right.rev or right.outPath or null));

  /**
    Resolve a one-level flake input by trying the provided aliases in order.
    The lookup is case-insensitive. It lowercases the actual keys in `inputs`,
    lowercases each candidate name, then delegates ordered resolution to `byPaths`.
    This catches case-only variations such as:
  ```nix
    ai
    AI
    llm
    LLM
    editorVscode
    editorVSCode
    EDITORVSCODE
  ```

    Semantic aliases must still be listed explicitly. For example,
    nixPackagesStable, nixpkgsStable, and nixpkgs-stable are different
    names, not merely case variants.

    When the resolved value is an attribute set (e.g. a flake), the actual
    matched key from `inputs` — original casing preserved — is appended as
    `name`. Values resolved to `default` (i.e. none of `names` matched) are
    never tagged, since no lookup actually succeeded.

    # Dependencies
    - attrsets.resolution.byPaths
    - strings.transformation.toLowerCase

    # Type
    byNames :: {
      inputs :: AttrSet,
      names :: [string],
      default? :: a
    } -> a

    # Examples
    byNames {
      inputs.AI = "llm-agents";
      names = ["ai" "llm" "llm-agents"];
      default = null;
    }
    # => "llm-agents"

    byNames {
      inputs.secretsManager = someFlake;
      names = ["secretManager" "age" "secretsManager" "agenix"];
      default = null;
    }
    # => someFlake // { name = "secretsManager"; }

    byNames {
      inputs.nixpkgs-stable = "stable";
      names = ["nixPackagesStable" "nixpkgsStable" "nixpkgs-stable"];
      default = null;
    }
    # => "stable"
  */
  byNames = {
    inputs,
    names,
    default ? {},
  }: let
    keys = attrNames inputs;
    paths = map (name: [(toLowerCase name)]) names;

    lowered = listToAttrs (
      map (name: {
        name = toLowerCase name;
        value = inputs.${name};
      })
      keys
    );

    originals = listToAttrs (
      map (name: {
        name = toLowerCase name;
        value = name;
      })
      keys
    );

    value = byPaths {
      attrset = lowered;
      inherit paths default;
    };
    found = byPaths {
      attrset = originals;
      inherit paths;
      default = null;
    };
  in
    if isNotEmpty value && found != null && isAttrs value
    then value // {name = found;}
    else value;

  /**
  Normalises the inputs of a flake.

  Accepts one of:
    - an inputs attrset
    - `{ inputs, inputMap? }`
    - `{ flake = { inputs, ... }; inputMap? }`
    - a previous `mkInputs` result (has `__meta.defined`; returned as is)
    - a path or string (not yet resolved; throws with guidance)

  # Returns
  __meta: { resolution, derived, defined } — the full resolution state.
  derived: caches, selection, core, home, and each resolved home input at top level.
  defined: The unmodified `inputs` block from the original flake.
  caches: Binary cache definitions (`sub`, `key`, `when`) for resolved inputs.
  selection: Which inputs to read packages from.
    core = { attrs = "legacyPackages"; names = [...]; }
    home = { attrs = "packages"; names = [...]; }
  nixpkgs, nixpkgs-stable?, nixpkgs-unstable?: Resolved channels. The stable
    and unstable entries appear only when their rev differs from `nixpkgs`.
  Plus each resolved home input at the top level, keyed by its canonical name.
  Inputs that don't resolve are empty.

  # Type
  ```nix
  mkInputs :: AttrSet | Path | String -> AttrSet
  ```
  */
  mkInputs = value:
    if isAttrs value && (value ? __meta.defined)
    then value
    else let
      args =
        if isAttrs value && (value ? flake || value ? path || value ? inputs)
        then value
        else if isAttrs value
        then {inputs = value;}
        else if isPath value || isString value
        then
          # TODO: resolve path/string flake refs into an inputs attrset.
          #
          # Currently unimplemented — `args = {path = value;}` has no
          # `inputs` key, so the lookup below would fail. Reject loudly
          # instead of producing a malformed result.
          #
          # Implementation notes for when this is picked up:
          #   1. Build a flakeref: `"path:${toString value}"` for a `path`
          #      value; for a `string`, decide whether it's already a valid
          #      flakeref (`github:...`, `path:...`) and pass through, or
          #      coerce to `path:` if it looks like a local path.
          #   2. Resolve with `builtins.getFlake ref` and take `.inputs`.
          #      This requires the flake to be locked (flake.lock present)
          #      or evaluation to be impure; document that requirement.
          #   3. Recursively call `normalize` on the resulting inputs if
          #      you want the `? __meta` idempotency guard above to
          #      short-circuit; otherwise return `{inputs = <resolved>;}`
          #      and let the `isAttrs value && ? inputs` branch do the work.
          #   4. Add a test: `normalize "/path/to/flake"` yields the same
          #      shape as `normalize { inputs = (getFlake ...).inputs; }`.
          throw (
            withContext {
              name = "normalize";
              context = "resolving a path/string flake ref into inputs";
              assertion = false;
              message = "path/string flake refs are not yet supported by `normalize`; pass `{ inputs = ...; }` or `{ flake = ...; }` explicitly. See the TODO in sources/inputs.nix.";
            }
          )
        else
          throw (
            withContext {
              name = "normalize";
              context = "validating normalize value";
              assertion = false;
              message = "expected an inputs attrset, `{ inputs }`, `{ flake }`, `{ path }`, a previous normalize result, or a path/string";
            }
          );

      inputs =
        if (args ? inputs) || (args ? flake.inputs)
        then args.inputs or args.flake.inputs
        else
          throw (
            withContext {
              name = "normalize";
              context = "extracting inputs from argument";
              assertion = false;
              message = "argument has no resolvable `inputs` (tried inputs, flake.inputs)";
            }
          );

      inputMap =
        {nixpkgs = args.nixpkgsTag or "nixpkgs";}
        // (args.inputMap or (args.maps or (args.tags or {})));

      resolved = let
        tryNames = names: byNames {inherit inputs names;};
        resolve = canonical: spec:
          tryNames (
            optional (inputMap ? ${canonical}) inputMap.${canonical}
            ++ spec.names
          );

        flat = mapAttrs resolve (registry.core // registry.home);

        core = let
          inherit (flat) nixpkgs nixpkgs-stable nixpkgs-unstable;
          nixpkgs' =
            if isNotEmpty nixpkgs
            then nixpkgs
            else if isNotEmpty nixpkgs-unstable
            then nixpkgs-unstable
            else if isNotEmpty nixpkgs-stable
            then nixpkgs-stable
            else throw "nixpkgs is required";
        in
          {nixpkgs = nixpkgs';}
          // optionalAttrs (differentRev nixpkgs-unstable nixpkgs')
          {inherit nixpkgs-unstable;}
          // optionalAttrs (differentRev nixpkgs-stable nixpkgs')
          {inherit nixpkgs-stable;};

        home = let
          known = intersectAttrs registry.home flat;
          # Original input keys already matched by the registry.
          claimed = catAttrs "name" (attrValues flat);
          other = removeAttrs inputs (claimed ++ ["self"]);
        in
          other // known;
      in {
        inherit core home;
        flat = core // home;
      };
      inherit (resolved) core home;

      selection = {
        core = {
          attrs = "legacyPackages";
          names = attrNames core;
        };
        home = {
          attrs = "packages";
          names = attrNames (filterAttrs (_: isNotEmpty) home);
        };
      };
      caches = mkCaches resolved.flat;

      defined = inputs;
      derived = {inherit caches selection;} // core // home;
      __meta = {
        resolution = resolved;
        inherit derived defined;
      };
    in
      derived // {inherit __meta;};
in
  with meta.exports;
    internal
    // {
      __rootAliases = external;
      __docs = meta.doc;
    }

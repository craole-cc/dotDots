{__, ...}: let
  meta = let
    doc = ''
      # Core Software [Layer 3]

      NixOS system configuration builders for core software concerns.

      Provides `mkNix` for declarative Nix daemon configuration - including
      binary cache auto-detection, experimental features, and file descriptor
      limits - and `mkMaintenance` for automated store maintenance via `nh`
      with convenience shell aliases.

      ## Cache Resolution

      `mkNix` resolves binary caches in two layers:

      - `common`: auto-detected from the flake lock file and kernel selection.
        Numtide is injected when any input is owned by `numtide`. Nyx/Chaotic
        is injected when a CachyOS kernel is requested.
      - `custom`: declared in `host.caches`, merged over `common` via
        `recursiveUpdate` so per-host overrides win.

      Entries with `enable = false` are filtered out before use.

      ## Maintenance

      `mkMaintenance` enables `nh clean` on a timer with a retention policy
      of 3 days or 5 generations, whichever is greater. It also exposes shell
      aliases for manual store operations:

      - `nix-clean`    - run `nh clean` with the configured retention policy
      - `nix-gc`       - run `nix store gc`
      - `nix-optimise` - run `nix store optimise`
      - `nix-repair`   - run `nix store verify --repair`

      ## Dependencies

      ## Dependencies

      - `__.sources.predicates`    - lockFileHas
      - `__.attrsets.*`            - construction, merging, transformation
      - `__.modules.construction`  - mkForce
    '';
    functions = {inherit mkNix mkMaintenance mkFetch;};
    exports = {
      local = functions;
      alias = {
        inherit (functions) mkNix;
        mkNixMaintenance = mkMaintenance;
      };
    };
  in {inherit doc exports functions;};

  inherit (__.attrsets.access) attrValues;
  inherit (__.attrsets.aggregation) recursiveUpdate;
  inherit (__.attrsets.transformation) filterAttrs;
  inherit (__.filesystem.access) readFile;
  inherit (__.lists.construction) concatLists toList;
  inherit (__.lists.predicates) all;
  inherit (__.lists.transformation) uniqueStrings;
  inherit (__.modules.construction) mkForce;
  inherit (__.sources.access) getExe';
  inherit (__.strings.construction) concat;
  inherit (__.strings.transformation) escapeShellArg;
  /**
    Build a NixOS configuration fragment for the Nix daemon and system state.

    Detects required binary caches from the flake lock file and kernel selection,
    merges them with any host-declared overrides, and emits `nix.settings`,
    `system.stateVersion`, and the nix-daemon file descriptor limit.

    # Type
  ```nix
    mkNix :: { host :: AttrSet, pkgs :: AttrSet, tree :: AttrSet } -> AttrSet
  ```

    # Examples
  ```nix
    mkNix { inherit host pkgs tree; }
    # => {
    #   system.stateVersion = "25.11";
    #   nix.settings = {
    #     experimental-features = [ "nix-command" "flakes" "pipe-operators" ];
    #     substituters = [ "https://cache.numtide.com" "https://nyx-cache.chaotic.cx/" ];
    #     trusted-public-keys = [ "cache.numtide.com-1:..." "nyx-cache.chaotic.cx:..." ];
    #     ...
    #   };
    #   systemd.services.nix-daemon.serviceConfig.LimitNOFILE = "65536 1048576";
    # }
  ```
  */
  mkNix = {
    host,
    pkgs,
    inputs,
    kernel ? (host.packages.kernel or null),
    caches ? (host.caches or {}),
    max-jobs ? (host.hardware.cpu.cores or "auto"),
    stateVersion ? host.stateVersion,
    system ? host.system,
    ...
  }: let
    caches' = let
      context = {inherit host pkgs kernel;};
      active = cache:
        cache.enable or (
          (cache.when or (_: true)) context
        );
      result = attrValues (
        filterAttrs (_: active)
        (recursiveUpdate (inputs.caches or {}) caches)
      );
    in
      assert all (cache: cache ? sub && cache ? key) result; result;
  in {
    nixpkgs = {
      hostPlatform = system;
    };

    system = {
      inherit stateVersion;
    };

    nix = {
      settings = {
        inherit max-jobs;
        experimental-features = ["nix-command" "flakes" "pipe-operators"];
        trusted-users = ["@wheel"];
        substituters = uniqueStrings (map (cache: cache.sub) caches');
        trusted-public-keys = uniqueStrings (concatLists (map (cache: toList cache.key) caches'));
      };
    };

    systemd = {
      services.nix-daemon.serviceConfig.LimitNOFILE = mkForce "65536 1048576";
    };
  };

  mkFetch = {
    name ? "sysfo",
    toolkit ? __.tools.construction.mkToolkit {inherit inputs pkgs;},
    inputs ? {},
    pkgs,
    paths,
  }:
    toolkit.write.binWith name (with pkgs; [
      fastfetch
      nitch
      onefetch
      tokei
      git
    ]) (readFile (paths.store.lib.sh + "/data/fetch"));

  /**
  Build a NixOS configuration fragment for automated Nix store maintenance.

  Enables `nh clean` on a systemd timer with a retention policy of 3 days or
  3 generations, whichever is greater. It also exposes shell aliases for manual
  store operations, keyed off `host.paths.flake`.

  # Type
  > mkMaintenance :: { flake :: String, pkgs :: AttrSet } -> AttrSet

  # Examples
  - mkMaintenance { flake = "/home/craole/.dots"; inherit pkgs; }
  ```nix
  {
      programs.nh = {
        clean = {
          enable = true;
          extraArgs = "--keep-since 3d --keep 3";
        };
        enable = true;
        flake = "/home/craole/.dots";
      };
      environment = { ... };
    }
  ```
  */
  mkMaintenance = {
    toolkit,
    repo,
    pkgs,
    keep,
    paths,
    ...
  }: let
    inherit (repo) name home;
    keepArgs = concat " " keep.args;
    fetch = mkFetch {
      inherit pkgs paths toolkit;
      name = "fetch";
    };
    fetchCommand = getExe' fetch "fetch";
  in {
    programs = {
      nh = {
        clean = {
          enable = true;
          extraArgs = keepArgs;
        };
        enable = true;
        flake = home;
      };
    };

    environment = {
      systemPackages = [fetch];
      shellAliases = {
        "${name}-switch" = "nh os switch ${home}";
        "${name}-update" = "nix flake update --flake ${home}";
        "${name}-upgrade" = "nix flake update --flake ${home} && nh os switch ${home}";
        "${name}-boot" = "nh os boot ${home}";
        "${name}-test" = "nh os test ${home}";
        "${name}-build" = "nh os build ${home}";
        "${name}-clean" = "nh clean all ${keepArgs}";
        "${name}-clean-all" = "nh clean all --keep 1";
        "${name}-gc" = "nix store gc";
        "${name}-gens" = "nh os info";
        "${name}-optimise" = "nix store optimise";
        "${name}-repair" = "nix store verify --repair";
        "${name}-dev" = "nix develop ${home}";
        "${name}-dev-ai" = "nix develop ${home}#ai";
        "${name}-dev-core" = "nix develop ${home}#core";
        "${name}-dev-extras" = "nix develop ${home}#extras";
        "${name}-dev-full" = "nix develop ${home}#full";
        "${name}-dev-media" = "nix develop ${home}#media";
        "${name}-dev-minimal" = "nix develop ${home}#minimal";
        "${name}-repl" = "nix repl ${home}#repl";
        "${name}-cd" = "cd ${home}";
        "${name}-fetch" = "${fetchCommand} ${escapeShellArg home}";
        "${name}-fetch-full" = "${fetchCommand} --full ${escapeShellArg home}";
      };
    };
  };
in
  meta.exports.local
  // {
    __docs = meta.doc;
    __rootAliases = meta.exports.alias;
  }

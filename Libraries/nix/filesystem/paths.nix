{
  _,
  __moduleRef,
  lib,
  src,
  paths,
  ...
}: let
  inherit (_.attrsets.access) getIn;
  inherit (_.content.empty) isNotEmpty;
  inherit (_.content.fallback) orDefault firstNonEmpty;
  inherit (_.debug.assertions) mkTest;
  inherit (_.debug.module) mkModuleDebug;
  inherit (_.debug.runners) runTests;
  inherit (_.types.predicates) isList;
  inherit (builtins) getEnv;
  inherit (lib.asserts) assertMsg;
  inherit (lib.attrsets) mapAttrs mapAttrsRecursive mapAttrsToList;
  inherit (lib.filesystem) dirOf;
  inherit (lib.lists) elemAt head toList;
  inherit
    (lib.strings)
    concatStringsSep
    hasPrefix
    hasSuffix
    removePrefix
    removeSuffix
    splitString
    concatMapStringsSep
    ;
  inherit (lib.trivial) pathExists;

  debug = mkModuleDebug __moduleRef;

  exports = rec {
    internal = {
      inherit
        construct
        mkDefault
        getDefaults
        flake
        flakeOrNull
        source
        ;
      flakePath = flakeOrNull;
    };

    external = {
      inherit (internal) flakePath;
    };
  };

  mkPath = {
    root,
    stem,
  }: "${root}/${
    if isList stem
    then concatStringsSep "/" stem
    else stem
  }";

  concat = prefix: parts: let
    base = toString prefix;
  in
    if parts == []
    then base
    else "${base}/${concatStringsSep "/" parts}";

  mapStems = prefix:
    mapAttrsRecursive (_: concat prefix);

  stems = {
    default = [];
    libs = rec {
      nix = ["Libraries" "nix"];
      shellscript = ["Libraries" "shellscript"];
      rust = ["Libraries" "rust"];
      default = nix;
    };

    api = rec {
      default = ["API" "nix"];
      hosts = default ++ ["hosts"];
      users = default ++ ["users"];
    };

    pkgs = rec {
      default = ["Packages" "nix"];
      global = default ++ ["global"];
      core = default ++ ["core"];
      home = default ++ ["home"];
      overlays = default ++ ["overlays"];
      plugins = default ++ ["plugins"];
    };

    templates = rec {
      default = ["Templates" "nix"];
      rust = default ++ ["rust"];
    };

    images = rec {
      default = ["Assets" "Images"];
      ascii = default ++ ["ascii"];
      logo = default ++ ["logo"];
      wallpaper = default ++ ["wallpaper"];
    };
  };

  roots = {
    store = builtins.path {
      path = ./.;
      name = "dotDots";
    };
    local = ./.;
  };

  resolved = {
    store = mapStems roots.store stems;
    local = mapStems roots.local stems;
  };

  mkPaths = root: {
    inherit root;

    default = mkPath {
      inherit root;
      stem = [];
    };
    libs = let
      nix = mkPath {
        inherit root;
        stem = ["Libraries" "nix"];
      };
      shellscript = mkPath {
        inherit root;
        stem = ["Libraries" "shellscript"];
      };
      rust = mkPath {
        inherit root;
        stem = ["Libraries" "rust"];
      };
    in {
      default = nix;
      inherit nix shellscript rust;
    };
    api = let
      default = mkPath {
        inherit root;
        stem = ["API" "nix"];
      };
      hosts = mkPath {
        root = default;
        stem = "hosts";
      };
      users = mkPath {
        root = default;
        stem = "users";
      };
    in {inherit default hosts users;};
    pkgs = let
      default = mkPath {
        inherit root;
        stem = ["Packages" "nix"];
      };
      core = mkPath {
        root = default;
        stem = "core";
      };
      global = mkPath {
        root = default;
        stem = "global";
      };
      home = mkPath {
        root = default;
        stem = "home";
      };
      overlays = mkPath {
        root = default;
        stem = "overlays";
      };
      plugins = mkPath {
        root = default;
        stem = "plugins";
      };
    in {inherit default core global home overlays plugins;};
    templates = let
      default = mkPath {
        inherit root;
        stem = ["Templates" "nix"];
      };
      rust = mkPath {
        root = default;
        stem = "rust";
      };
    in {inherit default rust;};
    images = rec {
      default = mkPath {
        inherit root;
        stem = ["Assets" "Images"];
      };
      ascii = mkPath {
        root = default;
        stem = "ascii";
      };
      logo = mkPath {
        root = default;
        stem = "logo";
      };
      wallpaper = mkPath {
        root = default;
        stem = "wallpaper";
      };
    };
  };
  store = mkPaths ./.;
  local = mkPaths src;
  mkLocal = dots: mkPaths dots;

  /**
  Construct a file path from a root directory and a stem.

  The stem may be a string or a list of path segments (joined with `/`).

  # Type
  ```nix
  construct :: { root :: string, stem :: string | [string] } -> string
  ```

  # Examples
  ```nix
  construct { root = "/home/user"; stem = "documents/file.txt"; }
  # => "/home/user/documents/file.txt"

  construct { root = "/var"; stem = ["log" "app" "output.log"]; }
  # => "/var/log/app/output.log"
  ```
  */
  construct = {
    root,
    stem,
  }:
    assert assertMsg (isNotEmpty root) "root must not be empty";
    assert assertMsg (isNotEmpty stem) "stem must not be empty"; "${root}/${
      if isList stem
      then concatStringsSep "/" stem
      else stem
    }";

  /**
  Resolve a user/host path value to an absolute filesystem path.

  Supports the following prefixes in `default` (or in the resolved value
  from `user.paths`):

  - Absolute paths (`/…`) — returned unchanged
  - `root:/…`             — returned unchanged (caller strips prefix)
  - `dots:…` / `$DOTS/…` — resolved relative to `dots`
  - `home:…` / `$HOME/…` — resolved relative to `home`
  - Bare relative paths   — resolved relative to the effective root dir

  The lookup path `path` (list of strings) is used to query `user.paths`;
  `default` is used when the key is absent or empty.

  # Type
  ```nix
  mkDefault :: {
    default  :: string,
    root     :: string?,
    path     :: [string]?,
    dots     :: string,
    home     :: string,
    user     :: AttrSet,
  } -> string
  ```
  */
  mkDefault = {
    default,
    root ? "home",
    path ? [],
    dots,
    home,
    user,
  }: let
    #> Resolve the base directory
    absolute =
      if root == "dots"
      then dots
      else if root == "home" || root == ""
      then home
      else removeSuffix "/" root;

    #> Get the value from user.paths, falling back to default
    path' = toList path;
    relative = orDefault {
      value =
        if path' != []
        then
          getIn {
            attrs = user.paths or {};
            inherit path';
            default = null;
          }
        else null;
      inherit default;
    };
  in
    if (hasPrefix "/" relative) || (hasPrefix "root:" relative)
    then relative
    else if (hasPrefix "dots:" relative) || (hasPrefix "$DOTS/" relative)
    then dots + "/" + removePrefix "dots:" (removePrefix "$DOTS/" relative)
    else if (hasPrefix "home:" relative) || (hasPrefix "$HOME/" relative)
    then absolute + "/" + removePrefix "home:" (removePrefix "$HOME/" relative)
    else absolute + "/" + relative;

  /**
  Derive default paths for a user session (wallpapers, avatars, API, etc.)
  from host, user, and config context.

  # Type
  ```nix
  getDefaults :: { config, host, user, pkgs, paths? } -> AttrSet
  ```
  */
  getDefaults = {
    config,
    host,
    user,
    pkgs,
    paths ? {},
    ...
  }: let
    inherit
      (pkgs)
      coreutils
      fd
      imagemagick
      replaceVarsWith
      ripgrep
      writeShellScriptBin
      ;
    inherit (host.paths) dots;
    home = config.home.homeDirectory or (getEnv "HOME");

    wallpapers = let
      raw = getIn {
        attrs = user.paths or {};
        path' = ["wallpapers" "all"];
        default = null;
      };
      all =
        if isList raw
        then
          map (
            p:
              mkDefault {
                inherit home dots user;
                default = p;
              }
          )
          raw
        else [
          (mkDefault {
            inherit home dots user;
            path = ["wallpapers" "all"];
            default = "home:Pictures/Wallpapers";
          })
        ];

      primary = mkDefault {
        inherit home dots user;
        path = ["wallpapers" "primary"];
        default = head all;
      };

      dark = mkDefault {
        inherit home dots user;
        path = ["wallpapers" "dark"];
        default = primary + "/dark.jpg";
      };

      light = mkDefault {
        inherit home dots user;
        path = ["wallpapers" "light"];
        default = primary + "/light.jpg";
      };

      monitors =
        mapAttrs (
          name: cfg: let
            transformation = cfg.transform or 0;
            rotation =
              if transformation == 1
              then 90
              else if transformation == 2
              then 180
              else if transformation == 3
              then 270
              else 0;

            isRotated = rotation == 90 || rotation == 270;
            isFlipped = rotation == 180;

            resolution =
              if isRotated
              then let
                parts = splitString "x" cfg.resolution;
                width = elemAt parts 0;
                height = elemAt parts 1;
              in "${height}x${width}"
              else cfg.resolution;

            directory = mkDefault {
              inherit home dots user;
              path = ["wallpapers" "monitors" name "directory"];
              default = primary + "/${resolution}";
            };
            monDark = mkDefault {
              inherit home dots user;
              path = ["wallpapers" "monitors" name "dark"];
              default = directory;
            };
            monLight = mkDefault {
              inherit home dots user;
              path = ["wallpapers" "monitors" name "light"];
              default = directory;
            };
            cache = directory + "/.cache";
            current = primary + "/current-${name}.jpg";
            manager = replaceVarsWith {
              src = ./wallman.sh;
              name = "wallman-${name}";
              replacements = {
                inherit
                  name
                  resolution
                  directory
                  current
                  ;
                cmdConvert = "${imagemagick}/bin/convert";
                cmdFd = "${fd}/bin/fd";
                cmdRg = "${ripgrep}/bin/rg";
                cmdLn = "${coreutils}/bin/ln";
                cmdShuf = "${coreutils}/bin/shuf";
                cmdRealpath = "${coreutils}/bin/realpath";
                cachePolarity = "${cache}/polarity.txt";
                cachePurity = "${cache}/purity.txt";
                cacheCategory = "${cache}/category.txt";
                cacheFavorite = "${cache}/favorite.txt";
              };
              isExecutable = true;
            };
          in {
            inherit
              cache
              current
              isFlipped
              isRotated
              manager
              name
              resolution
              rotation
              transformation
              ;
            dark = monDark;
            light = monLight;
            directory = directory;
          }
        )
        host.devices.display;

      #> Global wallpaper manager
      manager = writeShellScriptBin "wallman" ''
        #!/bin/sh
        set -eu

        if [ $# -lt 1 ]; then
          printf "Usage: %s <command> [options]\n" "$0" >&2
          exit 1
        fi

        ${concatMapStringsSep "\n" (mgr: ''${mgr} "$@" || true'') (
          mapAttrsToList (_: cfg: cfg.manager) monitors
        )}
      '';
    in {
      inherit all primary dark light monitors manager;
    };

    avatars = {
      session = mkDefault {
        inherit home dots user;
        path = ["avatars" "session"];
        default = "root:/assets/kurukuru.gif";
      };
      media = mkDefault {
        inherit home dots user;
        path = ["avatars" "media"];
        default = "root:/assets/kurukuru.gif";
      };
    };

    api = {
      host = mkDefault {
        inherit home dots user;
        default = "dots:API/hosts/${host.name}/default.nix";
      };
      user = mkDefault {
        inherit home dots user;
        default = "dots:API/users/${user.name}/default.nix";
      };
    };

    exports = {
      inherit api avatars dots home wallpapers;
      libs.shellscript = dots + "/Bin/shellscript";
    };
  in
    paths // exports;

  /**
  Try to resolve a flake root path. Returns the directory string if found,
  or null if the path is not a valid flake root.

  # Type
  ```nix
  tryFlake :: { self? :: AttrSet, path? :: path | string } -> string | null
  ```
  */
  flakeOrNull = {
    self ? {},
    path ? src,
  }: let
    pathStr = toString path;
  in
    if isNotEmpty (self.outPath or null)
    then self.outPath
    else if hasSuffix "/flake.nix" pathStr && pathExists pathStr
    then dirOf pathStr
    else if pathExists (pathStr + "/flake.nix")
    then pathStr
    else null;

  /**
  Resolve a flake root path, throwing if it cannot be determined.

  # Type
  ```nix
  flake :: { self? :: AttrSet, path? :: path | string } -> string
  ```
  */
  flake = {
    self ? {},
    path ? src,
  }: let
    result = flakeOrNull {inherit self path;};
  in
    if result != null
    then result
    else
      throw (debug.mkError {
        function = "flake";
        message = "'${toString path}' is not a valid flake path";
      });

  /**
  Build the `nixpkgs` source attribute set appropriate for the host class.

  Darwin uses `source`; NixOS uses `flake.source`.

  # Type
  ```nix
  source :: { host? :: AttrSet, root? :: any, inputs? :: AttrSet } -> AttrSet
  ```
  */
  source = {
    host ? {},
    root ? null,
    inputs ? {},
    ...
  }: let
    resolvedRoot = firstNonEmpty [
      root
      (inputs.nixpkgs or null)
    ];
  in
    if (host.class or "nixos") == "darwin"
    then {source = resolvedRoot;}
    else {flake.source = resolvedRoot;};
in
  exports.internal // {_rootAliases = exports.external;}

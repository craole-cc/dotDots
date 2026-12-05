{
  __,
  __defaults,
  # __moduleRef,
  ...
}: let
  exports = rec {
    external = {
      inherit groundPath constructPath mkPath concatPath normalizePath;
    };
    internal =
      external
      // {
        ground = groundPath;
        construct = constructPath;
      };
  };

  inherit (__.filesystem.predicates) pathExists;
  inherit (__.types.predicates) isAttrs isList isPath isString typeOf;
  inherit (__.strings.construction) concatStringsSep;
  inherit (__.strings.predicates) hasPrefix;

  src = __defaults.paths.repo.src.store; # TODO: This has got to be temporary

  /**
    Join a root and stem into a single path string.

    Both `root` and `stem` may be a plain string or a list of path segments;
    lists are joined with `/` before concatenation.

    # Type
  ```
    concat :: { root :: string | [string], stem :: string | [string] } -> string
  ```

    # Examples
  ```nix
    concat { root = "/home/user"; stem = "documents/file.txt"; }
    # => "/home/user/documents/file.txt"

    concat { root = ["home" "user"]; stem = ["documents" "file.txt"]; }
    # => "/home/user/documents/file.txt"
  ```
  */
  concatPath = {
    root,
    stem,
  }: "${normalizePath root}/${normalizePath stem}";

  normalizePath = part:
    if isList part
    then concatStringsSep "/" part
    else part;

  /**
  Convert any path-like value into a normalized `{ store, local }` pair.

  `store` is a proper Nix path value (importable as a module, usable in
  `imports`). `local` is a string for interpolation and display. When the
  resolved path does not exist on disk, `store` is `null` and `local` is
  still returned.

  Accepts any of:
  - a Nix path literal  (`./foo`, `/abs/path`)
  - an absolute string  (`"/abs/path"`)
  - a relative string   (`"rel/path"`) - resolved against `src`
  - a list of segments  (`["a" "b"]`) - joined and resolved against `src`

  # Type
  ```
  mkPath :: path | string | [string]
          -> { store :: path | null, local :: string }
  ```

  # Examples
  ```nix
  mkPath ./.
  # => { store = "/nix/store/…-path"; local = "/home/…/dotDots"; }

  mkPath "/home/user/docs"
  # => { store = "/nix/store/…-path"; local = "/home/user/docs";

  mkPath "Libraries"
  # => { store = "/nix/store/…-path"; local = "/home/…/dotDots/Libraries"; }

  mkPath ["Libraries" "nix"]
  # => { store = "/nix/store/…-path"; local = "/home/…/dotDots/Libraries/nix"; }

  mkPath { path = ./Libraries; name = "libs"; }
  # => { store = "/nix/store/…-libs"; local = "/home/…/dotDots/Libraries"; }

  mkPath { path = ./file.txt; recursive = false; sha256 = "sha256-…"; }
  # => { store = "/nix/store/…-path"; local = "/home/…/dotDots/file.txt"; }

  mkPath "/nonexistent"
  # => { store = null; local = "/nonexistent"; }
  ```
  */
  mkPath = arg: let
    #> Unpack into a normalized attrset
    unpacked =
      if isAttrs arg
      then arg
      else {path = arg;};
    raw = unpacked.path or arg;

    #> Normalize raw → absolute local string
    localStr =
      if isList raw
      then "${toString src}/${concatStringsSep "/" raw}"
      else if isPath raw
      then toString raw
      else if isString raw && (hasPrefix "/" raw || hasPrefix "$" raw)
      then raw
      else "${toString src}/${raw}";

    #> Resolve store path, null-safe
    storePath =
      if ((localStr == toString src) || hasPrefix "${toString src}/" localStr) && pathExists localStr
      then /. + localStr
      else null;
  in {
    store = storePath;
    local = localStr;
  };

  /**
    Resolve a root directory into a `{ store, local }` pair.

    Thin wrapper over `mkPath` that defaults `root` to `src`.

    # Type
  ```
    groundPath :: { root :: path? } -> { store :: path | null, local :: string }
  ```

    # Examples
  ```nix
    groundPath {}
    # => { store = /home/…/dotDots; local = "/home/…/dotDots"; }

    groundPath { root = ./Libraries; }
    # => { store = /home/…/dotDots/Libraries; local = "/home/…/dotDots/Libraries"; }

    groundPath { root = /nonexistent; }
    # => { store = null; local = "/nonexistent"; }
  ```
  */
  groundPath = {
    root ? src,
    name ? "dotDots",
  }:
    mkPath {
      path = root;
      inherit name;
    };

  /**
      Build a resolved `{ store, local, stem, root }` path from a root and a stem.

      `store` is a proper Nix path value safe to use in `imports`. `local` is a
      string for interpolation. `stem` is the normalized stem as a list. `root`
      is the resolved root path used to build `store`/`local`. Accepts flexible
      calling patterns - attrset, bare string, or bare list. Root defaults to
      `src`.

      # Type
  constructPath :: { root :: path?, stem :: string | [string]? } | string | [string]
            -> { store :: path | null, local :: string, stem :: [string], root :: path }

      # Examples
  ```nix
      constructPath {}
      # => { store = /home/…/dotDots; local = "/home/…/dotDots"; stem = []; root = /home/…/dotDots; }

      constructPath ["Libraries" "nix"]
      # => { store = /home/…/dotDots/Libraries/nix; local = "/home/…/dotDots/Libraries/nix"; stem = ["Libraries" "nix"]; root = /home/…/dotDots; }

      constructPath { stem = ["API" "nix" "hosts"]; }
      # => { store = /home/…/dotDots/API/nix/hosts; local = "/home/…/dotDots/API/nix/hosts"; stem = ["API" "nix" "hosts"]; root = /home/…/dotDots; }

      constructPath { root = ./Libraries; stem = ["nix"]; }
      # => { store = /home/…/dotDots/Libraries/nix; local = "/home/…/dotDots/Libraries/nix"; stem = ["nix"]; root = ./Libraries; }
  ```
  */
  constructPath = arg: let
    normalized =
      if isAttrs arg
      then arg
      else if isString arg || isList arg
      then {stem = arg;}
      else throw "construct: expected attrset, string, or list - got: ${typeOf arg}";

    root = normalized.root or src;
    stem = normalized.stem or [];
    stemList =
      if isList stem
      then stem
      else if stem == ""
      then []
      else [stem];
    stemString =
      if isList stem
      then concatStringsSep "/" stem
      else toString stem;
    absolute = hasPrefix "/" stemString;

    base = groundPath {inherit root;};

    joinStr = basePath:
      if basePath == null
      then null
      else if absolute
      then stemString
      else if stem == [] || stem == ""
      then toString basePath
      else
        concatPath {
          root = toString basePath;
          inherit stem;
        };

    joinPath = basePath:
      if basePath == null
      then null
      else if absolute
      then (mkPath stemString).store
      else if stem == [] || stem == ""
      then basePath
      else
        basePath
        + ("/"
          + (
            if isList stem
            then concatStringsSep "/" stem
            else stem
          ));
  in {
    store = joinPath base.store;
    local = joinStr base.local;
    stem = stemList;
    inherit root;
  };
in
  exports.internal

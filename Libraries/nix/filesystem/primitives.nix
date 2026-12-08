{
  __,
  __defaults,
  __moduleRef,
  ...
}: let
  meta = let
    doc = ''
      # Primitives [Layer 1]

      Filesystem path primitives that resolve a path into a `{ store, local }`
      pair.

      - `constructPath` (aliases `mkPath`, `mkFilePath`): main entry point.
        Takes a root and/or stem, returns `{ store, local, stem, root }`.
      - `concatPath`: plain string join. No filesystem access.
      - `normalizePath`: joins a value or list of segments with `/`.

      # The `{ store, local }` pair

      >`store`
      : a Nix path value or `null`. Safe for `imports` and `path + "/x"`.
        Inside a flake it points into `/nix/store`.

      >`local`
      : a string for the live checkout (e.g. `/home/user/.dots`), for
        interpolation, display and runtime use.

      Nix cannot recover the checkout location from a store path, so `local`
      must come from outside, in this order:

      1. `host.paths.roots.repo`
      2. `__defaults.paths.repo.src.local`
      3. the `DOTS` environment variable (impure evaluation only)

      If none qualify, `local` falls back to the store path.
      See: _defaultRoot_

      # Dependencies

      - `content.emptiness`     - isEmpty, isNotEmpty
      - `filesystem.predicates` - hasStorePrefix, isPair, isRootLike, pathExists
      - `strings.construction`  - concatString, tokenize
      - `lists.*`               - head, tail, concatMap, optional, filter
    '';
    functions = {
      inherit
        concatPath
        constructPath
        defaultRoot
        normalizePath
        resolveRoot
        ;
      concat = concatPath;
      construct = constructPath;
      normalizeFilePath = normalizePath;
      mkPath = constructPath;
      mkFilePath = constructPath;
    };
    exports = {
      local = functions;
      alias = {
        inherit concatPath constructPath;
        normalizeFilePath = normalizePath;
        mkPath = constructPath;
        mkFilePath = constructPath;
      };
    };
  in {inherit doc exports functions;};

  inherit (__.content.emptiness) isEmpty isNotEmpty;
  inherit (__.debug.format) mkExample;
  inherit (__.debug.module.mkModule __moduleRef) withDoc;
  inherit (__.filesystem.predicates) hasStorePrefix isPair isRootLike pathExists;
  inherit (__.lists.access) head tail;
  inherit (__.lists.aggregation) concatMap;
  inherit (__.lists.construction) optional;
  inherit (__.lists.transformation) filter;
  inherit (__.strings.construction) concatString optionalString tokenize;
  inherit (__.strings.predicates) hasPrefix;
  inherit (__.types.predicates) isAttrs isList isPath isString typeOf;

  /**
  Build the default root pair, used when a call does not supply its own root.

  # Input

  >`attrset` with any of:
  : _host_ - attrset, defaults to {}.
    - Its `paths.roots.repo` is the first candidate for `local`

  # Decisions

  - `store` is always `__defaults.paths.repo.src.store`.
  - `local` is the first candidate that is set and is not itself a store path:
    1. `host.paths.roots.repo`
    2. `__defaults.paths.repo.src.local`
    3. the `DOTS` environment variable
  - If none qualify, `local` falls back to the store path.

  # Output

  >`store`
  : the repo source path

  >`local`
  : the live checkout as a string, or the store path when none is known

  # Caveats

  - `DOTS` only works in impure evaluation; in pure evaluation it is `""` and
    skipped.
  - A fallback `local` is a store path, so it cannot point at the checkout.

  # Dependencies

  - `filesystem.predicates` - hasStorePrefix, isPair, isRootLike, pathExists
  - `strings.predicates`    - hasPrefix
  - `lists.access`          - head
  - `lists.transformation`  - filter

  # Type
  ```nix
  defaultRoot :: { host :: AttrSet ? } -> PathPair

  PathPair = { store :: path; local :: string; }
  ```

  # Examples

  - `defaultRoot {}`

  ```nix
  {
    store = /nix/store/…-source;
    local = "/home/user/.dots";
  }
  ```

  - `defaultRoot { host.paths.roots.repo = "/srv/dots"; }`

  ```nix
  {
    store = /nix/store/…-source;
    local = "/srv/dots";
  }
  ```
  */
  defaultRoot = {host ? {}}: let
    src = __defaults.paths.repo.src.store;

    candidates = [
      (host.paths.roots.repo or null)
      (__defaults.paths.repo.src.local or null)
      (
        #? impure only
        let
          env = builtins.getEnv "DOTS";
        in
          if env == ""
          then null
          else env
      )
    ];
    derived =
      filter
      (candidate: candidate != null && !(hasStorePrefix candidate))
      candidates;
  in {
    store = src;
    local =
      if derived != []
      then toString (head derived)
      else
        #? last resort: store path, no checkout known
        toString src;
  };

  /**
  Resolve one root-like value into a `{ store, local }` pair.

  # Input

  >`path pair` with any of:
  : _store_ - a Nix path value or `null`
  : _local_ - a string, or derived from `store` when missing
  - passed through
  - See: _isPair_

  >`path or string`
  : becomes `local = toString raw`

  >`resolve` _bool_
  : when `false`, the filesystem is never consulted

  # Decisions

  - For a path or string, `store` is the path itself (or `/. + local` for a
    string) when all of these hold:
    - `resolve` is true
    - the location exists
    - it is not a `$`-prefixed placeholder
  - Otherwise `store` is `null`.
  - `toString` on a path does not copy it into the store.

  # Output

  >`store`
  : path, or `null`

  >`local`
  : string, or `null` when a pair has neither side

  # Caveats

  - In pure flake evaluation `pathExists` on paths outside the store is
    restricted.

  # Dependencies

  - `filesystem.predicates` - pathExists, isPair
  - `strings.predicates`    - hasPrefix
  - `types.predicates`      - isPath

  # Type
  ```nix
  resolveRoot :: bool -> path | string | PathPair -> PathPair

  PathPair = { store :: path | null; local :: string | null; }
  ```

  # Examples

  - `resolveRoot true "/etc"`

  ```nix
  { local = "/etc"; store = /etc; }
  ```

  - `resolveRoot true "/nonexistent"`

  ```nix
  { local = "/nonexistent"; store = null; }
  ```

  - `resolveRoot false "/etc"`

  ```nix
  { local = "/etc"; store = null; }
  ```

  - `resolveRoot true { local = "/tmp/x"; store = ./.; }`

  ```nix
  { local = "/tmp/x"; store = ./.; }
  ```
  */
  resolveRoot = resolve: raw:
    if isPair raw
    then {
      store = raw.store or null;
      local =
        raw.local or (
          if raw.store != null
          then toString raw.store
          else null
        );
    }
    else let
      local = toString raw;
      live = resolve && !(hasPrefix "$" local) && pathExists local;
    in {
      inherit local;
      store =
        if !live
        then null
        else if isPath raw
        then raw
        else /. + local;
    };

  /**
  Turn a single value or a list of segments into one `/`-joined string.

  # Input

  >`string or path`
  : converted with `toString`

  >`list`
  : each element converted with `toString`, then joined with `/`

  # Decisions

  - `toString` does not copy paths into the store.
  - No slash de-duplication or segment cleanup.
  - See: _constructPath_ for cleanup

  # Output

  >`string`
  : the joined string

  # Dependencies

  - `strings.construction` - concatString
  - `types.predicates`     - isList

  # Type
  ```nix
  normalizePath :: string | path | [string | path] -> string
  ```

  # Examples

  - `normalizePath "a/b"`

  ```nix
  "a/b"
  ```

  - `normalizePath ["a" "b" "c"]`

  ```nix
  "a/b/c"
  ```

  - `normalizePath ./.`

  ```nix
  "/home/user/.dots"  # not copied
  ```
  */
  normalizePath = part:
    if isList part
    then concatString "/" (map toString part)
    else toString part;

  /**
  Join path pieces into a single string with `/`. Pure string work.

  # Input

  >`list`
  : pieces, each a string, path, or list of those

  >`attrset` with:
  : _root_ - string, path, or list
  : _stem_ - string, path, or list

  # Decisions

  - No filesystem access.
  - No `store`/`local` resolution.
  - No cleanup of empty segments.
  - See: _normalizePath_, _constructPath_

  # Output

  >`string`
  : the joined path

  # Dependencies

  - `strings.construction` - concatString
  - `types.predicates`     - isList

  # Type
  ```nix
  concatPath :: Input -> string

  Piece = string | path | [string | path]

  Input =
    [Piece]
    | { root :: Piece; stem :: Piece; }
  ```

  # Examples

  - `concatPath ["/home/user" "documents" "file.txt"]`

  ```nix
  "/home/user/documents/file.txt"
  ```

  - `concatPath { root = "/home/user"; stem = "documents/file.txt"; }`

  ```nix
  "/home/user/documents/file.txt"
  ```

  - `concatPath { root = ["/home" "user"]; stem = ["documents" "file.txt"]; }`

  ```nix
  "/home/user/documents/file.txt"
  ```
  */
  concatPath = args: let
    join = concatString "/";
  in
    if isList args
    then join (map normalizePath args)
    else
      join [
        (normalizePath args.root)
        (normalizePath args.stem)
      ];

  /**
  Build a resolved `{ store, local, stem, root }` record from a root and/or a
  stem. Also exported as `mkPath` and `mkFilePath`.

  # Input

  >`string, path, or list`
  : treated as the stem

  >`path pair` with any of:
  : _store_ - a Nix path value or `null`; safe for `imports` and `path + "/x"`
  : _local_ - a string for the live checkout, for interpolation and display
  - treated as the root, with an empty stem
  - See: _isPair_

  >`attrset` with any of:
  : _root_ - path, string, pair, or list
  : _stem_ - string, path, or list of those
  : _resolve_ - bool, defaults to true otherwise,
    - the filesystem is never consulted and
    - `store` is `null` everywhere, including `root.store`.
  : _host_ - attrset, defaults to {}.
    - Its `paths.roots.repo` supplies the default `local` root
    - See: _defaultRoot_

  # Decisions

  - `root` and `stem` are joined into one _list_.
  - If its first item is root-like
    - it becomes the root and the rest is the stem.
    - Otherwise, the whole list is the stem under `defaultRoot`.
  - A relative string such as `root = "Libraries"` is therefore a stem, and the reported `root` is the default one.
  - See: _isRootLike_

  # Output

  >`root` _{ store, local }_
  : the resolved root used for both sides

  >`stem`
  : list of string segments split on `/` with empty segments dropped

  >`local`
  : _root.local_ joined with the stem

  >`store`
  : _root.store_ joined with the stem, or `null` when the root has
    no store side, `resolve = false`, or the joined path does not exist

  - _store_ and _local_ are computed independently, so they may point at
    different trees (a live checkout and a flake snapshot).

  # Caveats

  - In pure flake evaluation `pathExists` on paths outside the store is restricted, so `store` may be `null` for live paths.
  - `local` equals the store path when no checkout location is known.

  # Dependencies

  - `filesystem.predicates` - pathExists, isPair, isRootLike
  - `filesystem.primitives` - defaultRoot, resolveRoot, concatPath
  - `content.emptiness`     - isEmpty, isNotEmpty
  - `strings.construction`  - concatString, tokenize
  - `lists.access`          - head, tail
  - `lists.aggregation`     - concatMap
  - `lists.construction`    - optional
  - `lists.transformation`  - filter
  - `types.predicates`      - isAttrs, isList, isPath, isString, typeOf

  # Type
  ```nix
  constructPath :: Input -> Result

  Input =
    string | path | [string | path]    # a stem
    | PathPair                         # a root, with an empty stem
    | {
        root    :: PathPair | path | string | [string | path] ?;
        stem    :: string | path | [string | path] ?;
        resolve :: bool ?;             # default true
        host    :: AttrSet ?;          # default {}
      }

  PathPair = { store :: path | null; local :: string | null; }

  Result = {
    store :: path | null;
    local :: string | null;
    stem  :: [string];
    root  :: PathPair;
  }
  ```

  # Examples

  - `constructPath {}`

  ```nix
  {
    local = "/home/user/.dots";
    root = {
      store = /nix/store/…-source;
      local = "/home/user/.dots";
    };
    stem = [];
    store = /nix/store/…-source;
  }
  ```

  - `constructPath ["Packages" "nix" "piia"]`
  - `constructPath "Packages/nix/piia"`

  ```nix
  {
    local = "/home/user/.dots/Packages/nix/piia";
    root = {…default…};
    stem = [
      "Packages"
      "nix"
      "piia"
    ];
    store = /nix/store/…-source/Packages/nix/piia;
  }
  ```

  - `constructPath "/etc/nginx"`

  ```nix
  {
    local = "/etc/nginx";
    root = {
      store = /etc/nginx;
      local = "/etc/nginx";
    };
    stem = [];
    store = /etc/nginx;
  }
  ```

  - `constructPath [./. "Packages" "nix"]`
  - A leading path becomes the root.

  ```nix
  {
    local = "/home/user/.dots/Packages/nix";
    root = {
      store = /home/user/.dots;
      local = "/home/user/.dots";
    };
    stem = [
      "Packages"
      "nix"
    ];
    store = /home/user/.dots/Packages/nix;
  }
  ```

  - `constructPath { root = { local = "/tmp/elsewhere"; store = ./.; }; stem = ["Packages" "nix"]; }`
  - _local_ and _store_ are computed independently.

  ```nix
  {
    local = "/tmp/elsewhere/Packages/nix";
    root = {
      store = /home/user/.dots;
      local = "/tmp/elsewhere";
    };
    stem = [
      "Packages"
      "nix"
    ];
    store = /home/user/.dots/Packages/nix;
  }
  ```

  - `constructPath { stem = "a/b"; resolve = false; }`
  - No filesystem access, so _store_ is `null` everywhere.

  ```nix
  {
    local = "/home/user/.dots/a/b";
    root = {
      store = null;
      local = "/home/user/.dots";
    };
    stem = [
      "a"
      "b"
    ];
    store = null;
  }
  ```

  - `constructPath { stem = ["does" "not" "exist"]; }`
  - The stem is missing on the store side, _local_ is built but _store_ is `null`.

  ```nix
  {
    local = "/home/user/.dots/does/not/exist";
    root = {
      store = /nix/store/…-source;
      local = "/home/user/.dots";
    };
    stem = [
      "does"
      "not"
      "exist"
    ];
    store = null;
  }
  ```

  - `constructPath { host.paths.roots.repo = "/srv/dots"; stem = "x"; }`
  - `host` supplies the default `local` root.

  ```nix
  {
    local = "/srv/dots/x";
    root = {
      store = /nix/store/…-source;
      local = "/srv/dots";
    };
    stem = ["x"];
    store = null;
  }
  ```
  */
  constructPath = arg: let
    toItems = x:
      if isList x
      then x
      else optional (isNotEmpty x) x;

    normalized =
      if isPair arg
      then {root = arg;}
      else if isAttrs arg
      then arg
      else if isString arg || isList arg || isPath arg
      then {stem = arg;}
      else
        throw (withDoc {
          function = "constructPath";
          message = "expected an attrset, string, path, or list - got: ${typeOf arg}";
          signature = "string | path | [string | path] | { root?, stem?, resolve?, host? } -> { store, local, stem, root }";
          input = arg;
          example = mkExample {
            cmd = ''constructPath ["Packages" "nix"]'';
            res = ''{ store = /…/Packages/nix; local = "/…/Packages/nix"; stem = ["Packages" "nix"]; root = {…}; }'';
          };
        });

    resolve = normalized.resolve or true;

    items =
      filter (item: item != null)
      (toItems (normalized.root or []) ++ toItems (normalized.stem or []));

    #? A leading root-like item (path, pair, absolute or $-string) is the root
    rooted = isNotEmpty items && isRootLike (head items);

    #? resolve = false means no store anywhere, including the root
    root = let
      resolved = resolveRoot resolve (
        if rooted
        then head items
        else defaultRoot {host = normalized.host or {};}
      );
    in
      if resolve
      then resolved
      else resolved // {store = null;};

    #? Everything after the root becomes clean string segments
    stem = concatMap (item: tokenize "/" (toString item)) (
      if rooted
      then tail items
      else items
    );
    hasStem = isNotEmpty stem;

    #? Lazy: only forced when root.store is non-null
    stored =
      root.store
      + (optionalString hasStem "/${concatPath stem}");
  in {
    inherit root stem;

    store =
      if root.store != null && pathExists stored
      then stored
      else null;

    local =
      if root.local != null
      then concatPath ([root.local] ++ stem)
      else null;
  };
in
  meta.exports.local
  // {
    __docs = meta.doc;
    __rootAliases = meta.exports.alias;
    __tests = let
      inherit (__.debug.assertions) mkTest;
      inherit (__.debug.runners) runTests;

      #? Deterministic root: no dependence on host, env, or the live filesystem
      root = {
        local = "/tmp/x";
        store = null;
      };
    in
      runTests {
        normalizePath = {
          string = mkTest {
            desired = "a/b";
            command = ''normalizePath "a/b"'';
            outcome = normalizePath "a/b";
          };
          list = mkTest {
            desired = "a/b/c";
            command = ''normalizePath ["a" "b" "c"]'';
            outcome = normalizePath ["a" "b" "c"];
          };
        };

        concatPath = let
          desired = "/home/user/documents/file.txt";
        in {
          list = mkTest {
            inherit desired;
            command = ''concatPath ["/home/user" "documents" "file.txt"]'';
            outcome = concatPath ["/home/user" "documents" "file.txt"];
          };
          attrs = mkTest {
            inherit desired;
            command = ''concatPath { root = "/home/user"; stem = "documents/file.txt"; }'';
            outcome = concatPath {
              root = "/home/user";
              stem = "documents/file.txt";
            };
          };
          attrsWithLists = mkTest {
            inherit desired;
            command = ''concatPath { root = ["/home" "user"]; stem = ["documents" "file.txt"]; }'';
            outcome = concatPath {
              root = ["/home" "user"];
              stem = ["documents" "file.txt"];
            };
          };
        };

        constructPath = {
          pairRootLocal = mkTest {
            desired = "/tmp/x/a/b";
            command = ''(constructPath { inherit root; stem = ["a" "b"]; }).local'';
            outcome =
              (constructPath {
                inherit root;
                stem = ["a" "b"];
              }).local;
          };
          pairRootNullStore = mkTest {
            desired = null;
            command = ''(constructPath { inherit root; stem = ["a" "b"]; }).store'';
            outcome =
              (constructPath {
                inherit root;
                stem = ["a" "b"];
              }).store;
          };
          stringSplitsOnSlash = mkTest {
            desired = ["a" "b"];
            command = ''(constructPath { inherit root; stem = "a/b"; }).stem'';
            outcome =
              (constructPath {
                inherit root;
                stem = "a/b";
              }).stem;
          };
          listFormsAreEquivalent = mkTest {
            desired = ["a" "b" "c"];
            command = ''(constructPath { inherit root; stem = ["a/b" "c"]; }).stem'';
            outcome =
              (constructPath {
                inherit root;
                stem = ["a/b" "c"];
              }).stem;
          };
          emptySegmentsDropped = mkTest {
            desired = ["a" "b"];
            command = ''(constructPath { inherit root; stem = ["a//b" ""]; }).stem'';
            outcome =
              (constructPath {
                inherit root;
                stem = ["a//b" ""];
              }).stem;
          };
          emptyStemIsRoot = mkTest {
            desired = "/tmp/x";
            command = "(constructPath { inherit root; }).local";
            outcome = (constructPath {inherit root;}).local;
          };
          barePairIsRoot = mkTest {
            desired = "/tmp/x";
            command = "(constructPath root).local";
            outcome = (constructPath root).local;
          };
          absoluteStringIsRoot = mkTest {
            desired = "/etc/nginx";
            command = ''(constructPath { stem = "/etc/nginx"; resolve = false; }).local'';
            outcome =
              (constructPath {
                stem = "/etc/nginx";
                resolve = false;
              }).local;
          };
          resolveFalseNullsStore = mkTest {
            desired = null;
            command = ''(constructPath { stem = "a/b"; resolve = false; }).root.store'';
            outcome =
              (constructPath {
                stem = "a/b";
                resolve = false;
              }).root.store;
          };
          hostSuppliesLocalRoot = mkTest {
            desired = "/srv/dots/x";
            command = ''(constructPath { host.paths.roots.repo = "/srv/dots"; stem = "x"; resolve = false; }).local'';
            outcome =
              (constructPath {
                host.paths.roots.repo = "/srv/dots";
                stem = "x";
                resolve = false;
              }).local;
          };
        };
      };
  }

{__, ...}: let
  meta = let
    doc = ''
      # Predicates [Layer 1]

      Boolean checks on paths, path-like values, and the `{ store, local }`
      pair used by `filesystem.primitives`.

      # Shapes

      >`path`
      : a Nix path value (`./foo`, `/etc`)

      >`path-like`
      : a path value or a string; see _isPathLike_

      >`root-like`
      : something `constructPath` will promote to a root: a path, a pair,
        or an absolute or `$`-prefixed string; see _isRootLike_

      >`path pair`
      : an attrset with `store` and/or `local`; see _isPair_

      # Store checks

      Two different questions, two different functions:

      - _hasStorePrefix_ - is it at or anywhere inside the store?
      - _isStorePath'_   - is it exactly one top-level store object?
        (`lib.strings.isStorePath`)

      # Dependencies

      - `lists.predicates`    - elem
      - `strings.predicates`  - hasPrefix, hasSuffix
      - `types.predicates`    - isAttrs, isPath, isString, isStorePath
      - `debug.assertions`    - mkTest, mkTest' (tests only)
      - `debug.runners`       - runTests (tests only)
    '';
    functions = {
      inherit
        flakeOrNull
        hasStorePrefix
        isExcludedFile
        isFlakePath
        isInExcludedFolder
        isNixFile
        isPair
        isPath'
        isPathLike
        isRootLike
        isStorePath'
        pathExists
        ;
      isLike = isPathLike;
    };
    exports = {
      local = functions;
      alias = functions;
    };
  in {
    inherit doc exports functions;
  };

  inherit (__.debug.assertions) mkTest mkTest';
  inherit (__.debug.runners) runTests;
  inherit (__.lists.predicates) elem;
  inherit (__.strings.predicates) hasPrefix hasSuffix;
  inherit (__.types.predicates) isAttrs isPath isStorePath isString;

  /**
  Check whether a value is a `{ store, local }` path pair.

  # Input

  >`any`
  : anything

  # Decisions

  - True for any attrset with a `store` key, a `local` key, or both.
  - Values of those keys are not inspected.

  # Output

  >`bool`

  # Caveats

  - An options attrset that happens to contain a `store` or `local` key is
    read as a pair. `constructPath` checks for a pair first, so avoid those
    key names in its options.

  # Dependencies

  - `types.predicates` - isAttrs

  # Type
  ```nix
  isPair :: any -> bool
  ```

  # Examples

  - `isPair { store = ./.; local = "/home/user/.dots"; }`

  ```nix
  true
  ```

  - `isPair { local = "/tmp/x"; }`

  ```nix
  true
  ```

  - `isPair { stem = "a"; }`

  ```nix
  false
  ```

  - `isPair "/etc"`

  ```nix
  false
  ```
  */
  isPair = x: isAttrs x && (x ? store || x ? local);

  /**
  Check whether a value can serve as a root in `constructPath`.

  # Input

  >`any`
  : anything

  # Decisions

  - True for:
    - a Nix path value
    - a path pair
    - a string starting with `/` (absolute)
    - a string starting with `$` (environment placeholder)
  - A relative string such as `"Libraries"` is not root-like; it is a stem.
  - Nothing is checked on disk.
  - See: _isPair_

  # Output

  >`bool`

  # Dependencies

  - `strings.predicates` - hasPrefix
  - `types.predicates`   - isPath, isString

  # Type
  ```nix
  isRootLike :: any -> bool
  ```

  # Examples

  - `isRootLike ./.`

  ```nix
  true
  ```

  - `isRootLike "/etc/nginx"`

  ```nix
  true
  ```

  - `isRootLike "$HOME/.dots"`

  ```nix
  true
  ```

  - `isRootLike "Libraries"`

  ```nix
  false
  ```
  */
  isRootLike = x:
    isPath x
    || isPair x
    || (isString x && (hasPrefix "/" x || hasPrefix "$" x));

  /**
  Check whether a path or string points at or inside the Nix store.

  # Input

  >`string or path`
  : converted with `toString`, which does not copy paths into the store

  >`anything else, including null`
  : always `false`

  # Decisions

  - Compares against `builtins.storeDir`, so any store path matches, not
    only the repo source.
  - Subpaths match too: `/nix/store/abc-source/x` is `true`.
  - Requires the `/` after the store dir, so `/nix/store` itself is `false`.
  - Prefix check only; the path is not required to exist.
  - See: _isStorePath'_ for the stricter check, which matches only a
    top-level store object and rejects subpaths.

  # Output

  >`bool`

  # Dependencies

  - `strings.predicates` - hasPrefix
  - `types.predicates`   - isPath, isString

  # Type
  ```nix
  hasStorePrefix :: any -> bool
  ```

  # Examples

  - `hasStorePrefix "/nix/store/abc-source"`

  ```nix
  true
  ```

  - `hasStorePrefix "/nix/store/abc-source/x"`

  ```nix
  true
  ```

  - `hasStorePrefix "/home/user/.dots"`

  ```nix
  false
  ```

  - `hasStorePrefix null`

  ```nix
  false
  ```
  */
  hasStorePrefix = value:
    isPathLike value && hasPrefix "${builtins.storeDir}/" (toString value);

  /**
  Resolve a flake root directory, or `null`.

  # Input

  >`attrset` with:
  : _path_ - string or path, either a directory or a `flake.nix` file

  # Decisions

  - A path ending in `/flake.nix` that exists gives its parent directory.
  - A directory containing `flake.nix` gives itself, as a string.
  - Anything else gives `null`.

  # Output

  >`string or null`
  : the flake directory

  # Caveats

  - Returns a string even when given a path value.

  # Dependencies

  - `strings.predicates` - hasSuffix

  # Type
  ```nix
  flakeOrNull :: { path :: string | path } -> string | null
  ```

  # Examples

  - `flakeOrNull { path = "/home/user/.dots"; }`

  ```nix
  "/home/user/.dots"
  ```

  - `flakeOrNull { path = "/home/user/.dots/flake.nix"; }`

  ```nix
  "/home/user/.dots"
  ```

  - `flakeOrNull { path = "/does/not/exist"; }`

  ```nix
  null
  ```
  */
  flakeOrNull = {path}: let
    pathStr = toString path;
  in
    if hasSuffix "/flake.nix" pathStr && pathExists pathStr
    then dirOf pathStr
    else if pathExists (pathStr + "/flake.nix")
    then pathStr
    else null;

  /**
  Check whether a path exists on disk at evaluation time.

  # Input

  >`string or path`
  : the location to test

  # Decisions

  - Thin wrapper over `builtins.pathExists`.
  - Useful for conditionally importing local files or setting fallbacks.

  # Output

  >`bool`

  # Caveats

  - The path must be accessible to the evaluator. In pure flake evaluation,
    paths outside the store are restricted.

  # Type
  ```nix
  pathExists :: string | path -> bool
  ```

  # Examples

  - `pathExists "/"`

  ```nix
  true
  ```

  - `pathExists "/this/path/does/not/exist"`

  ```nix
  false
  ```
  */
  pathExists = path: builtins.pathExists path;

  /**
  Check whether a value is a Nix path type (not a string).

  # Input

  >`any`
  : anything

  # Output

  >`bool`

  # Dependencies

  - `types.predicates` - isPath

  # Type
  ```nix
  isPath' :: any -> bool
  ```

  # Examples

  - `isPath' ./.`

  ```nix
  true
  ```

  - `isPath' "/etc"`

  ```nix
  false
  ```
  */
  isPath' = isPath;

  /**
  Check whether a value is exactly one top-level Nix store object.

  # Input

  >`any`
  : anything

  # Decisions

  - Same as `lib.strings.isStorePath`.
  - A subpath such as `/nix/store/abc-foo/bin` is `false`.
  - See: _hasStorePrefix_ to accept subpaths.

  # Output

  >`bool`

  # Dependencies

  - `types.predicates` - isStorePath

  # Type
  ```nix
  isStorePath' :: any -> bool
  ```

  # Examples

  - `isStorePath' "/nix/store/abc123-foo"`

  ```nix
  true
  ```

  - `isStorePath' "/nix/store/abc123-foo/bin"`

  ```nix
  false
  ```

  - `isStorePath' "/etc/hosts"`

  ```nix
  false
  ```
  */
  isStorePath' = isStorePath;

  /**
  Check whether a path refers to a `.nix` file.

  # Input

  >`string or path`
  : only the final segment is examined

  # Output

  >`bool`

  # Dependencies

  - `strings.predicates` - hasSuffix

  # Type
  ```nix
  isNixFile :: string | path -> bool
  ```

  # Examples

  - `isNixFile "/foo/bar.nix"`

  ```nix
  true
  ```

  - `isNixFile "/foo/bar"`

  ```nix
  false
  ```
  */
  isNixFile = file: hasSuffix ".nix" (baseNameOf file);

  /**
  Check whether the basename of a path matches an entry in an exclusion list.

  # Input

  >`string or path`
  : the file to test

  >`[string]`
  : file names to exclude

  # Decisions

  - Names are compared exactly; no globbing.

  # Output

  >`bool`

  # Dependencies

  - `lists.predicates` - elem

  # Type
  ```nix
  isExcludedFile :: string | path -> [string] -> bool
  ```

  # Examples

  - `isExcludedFile "/foo/default.nix" ["default.nix" "flake.nix"]`

  ```nix
  true
  ```

  - `isExcludedFile "/foo/bar.nix" []`

  ```nix
  false
  ```
  */
  isExcludedFile = path: filesToExclude: elem (baseNameOf path) filesToExclude;

  /**
  Check whether the immediate parent folder of a path is in an exclusion list.

  # Input

  >`string or path`
  : the file or folder to test

  >`[string]`
  : folder names to exclude

  # Decisions

  - Only the name of the parent folder is compared, not its full path.
  - Grandparents are not checked.

  # Output

  >`bool`

  # Dependencies

  - `lists.predicates` - elem

  # Type
  ```nix
  isInExcludedFolder :: string | path -> [string] -> bool
  ```

  # Examples

  - `isInExcludedFolder "/foo/review/bar.nix" ["review" "tmp"]`

  ```nix
  true
  ```

  - `isInExcludedFolder "/foo/src/bar.nix" ["review" "tmp"]`

  ```nix
  false
  ```
  */
  isInExcludedFolder = path: foldersToExclude:
    elem (baseNameOf (dirOf path)) foldersToExclude;

  /**
  Check whether a path is a valid flake root (contains a `flake.nix`).

  # Input

  >`string or path`
  : a flake directory or its `flake.nix`

  # Output

  >`bool`

  # Dependencies

  - See: _flakeOrNull_

  # Type
  ```nix
  isFlakePath :: string | path -> bool
  ```

  # Examples

  - `isFlakePath "/home/user/.dots"`

  ```nix
  true
  ```

  - `isFlakePath "/does/not/exist"`

  ```nix
  false
  ```
  */
  isFlakePath = path: (flakeOrNull {inherit path;}) != null;

  /**
  Check whether a value is path-like: a Nix path or a string.

  # Input

  >`any`
  : anything

  # Decisions

  - True for the two shapes a resolver should try to import or construct
    from, as opposed to an already-resolved value.
  - Nothing is checked on disk, and the string is not checked for
    well-formedness.

  # Output

  >`bool`

  # Dependencies

  - `types.predicates` - isPath, isString

  # Type
  ```nix
  isPathLike :: any -> bool
  ```

  # Examples

  - `isPathLike ./foo`

  ```nix
  true
  ```

  - `isPathLike "/abs/path"`

  ```nix
  true
  ```

  - `isPathLike { a = 1; }`

  ```nix
  false
  ```

  - `isPathLike null`

  ```nix
  false
  ```
  */
  isPathLike = value: isPath value || isString value;
in
  meta.exports.local
  // {
    __docs = meta.doc;
    __rootAliases = meta.exports.alias;
    __tests = let
      store = builtins.storeDir;
    in
      runTests {
        isNixFile = {
          detectsNixExtension = mkTest' true (isNixFile "/foo/bar.nix");
          rejectsNonNix = mkTest' false (isNixFile "/foo/bar.txt");
          rejectsNoExtension = mkTest' false (isNixFile "/foo/bar");
        };

        isExcludedFile = {
          detectsExcluded = mkTest {
            desired = true;
            outcome = isExcludedFile "/foo/default.nix" [
              "default.nix"
              "flake.nix"
            ];
            command = ''isExcludedFile "/foo/default.nix" ["default.nix" "flake.nix"]'';
          };
          allowsNonExcluded = mkTest {
            desired = false;
            outcome = isExcludedFile "/foo/bar.nix" [
              "default.nix"
              "flake.nix"
            ];
            command = ''isExcludedFile "/foo/bar.nix" ["default.nix" "flake.nix"]'';
          };
          emptyList = mkTest {
            desired = false;
            outcome = isExcludedFile "/foo/default.nix" [];
            command = ''isExcludedFile "/foo/default.nix" []'';
          };
        };

        isInExcludedFolder = {
          detectsExcludedParent = mkTest {
            desired = true;
            outcome = isInExcludedFolder "/foo/review/bar.nix" [
              "review"
              "tmp"
            ];
            command = ''isInExcludedFolder "/foo/review/bar.nix" ["review" "tmp"]'';
          };
          allowsNonExcludedParent = mkTest {
            desired = false;
            outcome = isInExcludedFolder "/foo/src/bar.nix" [
              "review"
              "tmp"
            ];
            command = ''isInExcludedFolder "/foo/src/bar.nix" ["review" "tmp"]'';
          };
          ignoresGrandparent = mkTest {
            desired = false;
            outcome = isInExcludedFolder "/review/src/bar.nix" ["review"];
            command = ''isInExcludedFolder "/review/src/bar.nix" ["review"]'';
          };
        };

        flakeOrNull = {
          rejectsNonExistentPath = mkTest {
            desired = null;
            outcome = flakeOrNull {path = "/this/path/does/not/exist/at/all";};
            command = ''flakeOrNull { path = "/this/path/does/not/exist/at/all"; }'';
          };
        };

        isFlakePath = {
          rejectsNonExistentPath = mkTest {
            desired = false;
            outcome = isFlakePath "/this/path/does/not/exist/at/all";
            command = ''isFlakePath "/this/path/does/not/exist/at/all"'';
          };
        };

        pathExists = {
          findsRoot = mkTest' true (pathExists "/");
          rejectsMissing = mkTest' false (pathExists "/this/path/does/not/exist/at/all");
        };

        isPath' = {
          acceptsPath = mkTest' true (isPath' ./.);
          rejectsString = mkTest' false (isPath' "/etc");
        };

        isPathLike = {
          acceptsPath = mkTest' true (isPathLike ./.);
          acceptsString = mkTest' true (isPathLike "/abs/path");
          rejectsAttrs = mkTest' false (isPathLike {a = 1;});
          rejectsNull = mkTest' false (isPathLike null);
        };

        isPair = {
          acceptsBoth = mkTest' true (isPair {
            store = null;
            local = "/x";
          });
          acceptsLocalOnly = mkTest' true (isPair {local = "/x";});
          acceptsStoreOnly = mkTest' true (isPair {store = null;});
          rejectsOtherAttrs = mkTest' false (isPair {stem = "a";});
          rejectsString = mkTest' false (isPair "/etc");
        };

        isRootLike = {
          acceptsPath = mkTest' true (isRootLike ./.);
          acceptsPair = mkTest' true (isRootLike {local = "/x";});
          acceptsAbsoluteString = mkTest' true (isRootLike "/etc/nginx");
          acceptsPlaceholder = mkTest' true (isRootLike "$HOME/.dots");
          rejectsRelativeString = mkTest' false (isRootLike "Libraries");
          rejectsList = mkTest' false (isRootLike ["a"]);
        };

        hasStorePrefix = {
          matchesStoreObject = mkTest' true (hasStorePrefix "${store}/abc-source");
          matchesSubpath = mkTest' true (hasStorePrefix "${store}/abc-source/x");
          rejectsStoreDirItself = mkTest' false (hasStorePrefix store);
          rejectsOutsideStore = mkTest' false (hasStorePrefix "/home/user/.dots");
          rejectsNull = mkTest' false (hasStorePrefix null);
          rejectsAttrs = mkTest' false (hasStorePrefix {local = "/x";});
        };

        isStorePath' = {
          matchesTopLevelObject = mkTest' true (isStorePath' "${store}/abc123-foo");
          rejectsSubpath = mkTest' false (isStorePath' "${store}/abc123-foo/bin");
          rejectsOutsideStore = mkTest' false (isStorePath' "/etc/hosts");
        };
      };
  }

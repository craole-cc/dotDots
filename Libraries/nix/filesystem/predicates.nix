{__, ...}: let
  exports = rec {
    internal = {
      inherit
        isExcludedFile
        isFlakePath
        isInExcludedFolder
        isNixFile
        isPath'
        isStorePath'
        pathExists
        isPathLike
        isPair
        isRootLike
        ;
      isLike = isPathLike;
    };
    external = internal;
  };

  inherit (__.debug.assertions) mkTest mkTest';
  inherit (__.debug.runners) runTests;
  inherit (__.lists.predicates) elem;
  inherit (__.types.predicates) isAttrs isPath isStorePath;
  inherit (__.strings.predicates) isString hasPrefix hasSuffix;

  isPair = x: isAttrs x && (x ? store || x ? local);
  isRootLike = x:
    isPath x
    || isPair x
    || (isString x && (hasPrefix "/" x || hasPrefix "$" x));

  flakeOrNull = {path}: let
    s = toString path;
  in
    if hasSuffix "/flake.nix" s && pathExists s
    then dirOf s
    else if pathExists (s + "/flake.nix")
    then s
    else null;

  /**
  Check whether a path exists on disk at evaluation time.

  Useful for conditionally importing local files or setting fallback
  configurations. Note: the path must be accessible to the Nix evaluator.

  # Type
  ```nix
  pathExists :: path | string -> bool
  ```
  */
  pathExists = path: builtins.pathExists path;

  /**
  Check whether a value is a Nix path type (not a string).

  # Type
  ```nix
  isPath :: any -> bool
  ```

  # Examples
  ```nix
  isPath /etc/hosts  # => true
  isPath "/etc"      # => false
  ```
  */
  isPath' = isPath;

  /**
  Check whether a value is a Nix store path.

  # Type
  ```nix
  isStorePath :: any -> bool
  ```

  # Examples
  ```nix
  isStorePath "/nix/store/abc123-foo"  # => true
  isStorePath "/etc/hosts"             # => false
  ```
  */
  isStorePath' = isStorePath;

  /**
  Check whether a path refers to a `.nix` file.

  # Type
  ```nix
  isNixFile :: path | string -> bool
  ```
  */
  isNixFile = file: hasSuffix ".nix" (baseNameOf file);

  /**
  Check whether the basename of a path matches any entry in an exclusion list.

  # Type
  ```nix
  isExcludedFile :: path | string -> [string] -> bool
  ```
  */
  isExcludedFile = path: filesToExclude: elem (baseNameOf path) filesToExclude;

  /**
  Check whether the immediate parent directory of a path is in an exclusion list.

  # Type
  ```nix
  isInExcludedFolder :: path | string -> [string] -> bool
  ```
  */
  isInExcludedFolder = path: foldersToExclude: elem (dirOf path) foldersToExclude;

  /**
  Check whether a path is a valid flake root (contains a `flake.nix`).

  # Type
  ```nix
  isFlakePath :: path | string -> bool
  ```
  */
  isFlakePath = path: (flakeOrNull {inherit path;}) != null;

  /**
  Whether a value is path-like - either a Nix path literal or a string,
  the two forms `importAttrs`/`construct`/etc. accept as an unresolved
  location. Does not check that the path/string actually exists or is
  well-formed - only that it's one of the two shapes that a resolver
  function should attempt to import/construct from, as opposed to an
  already-resolved value.

  # Type
  ```nix
  isPathLike :: a -> bool
  ```

  # Examples
  ```nix
  isPathLike ./foo        # => true
  isPathLike "/abs/path"  # => true
  isPathLike { a = 1; }   # => false
  isPathLike null         # => false
  ```
  */
  isPathLike = value: isPath value || isString value;
in
  exports.internal
  // {
    __rootAliases = exports.external;
    __tests = runTests {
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
      };

      tryFlake = {
        rejectsNonExistentPath = mkTest {
          desired = null;
          outcome = flakeOrNull {path = "/this/path/does/not/exist/at/all";};
          command = ''tryFlake { path = "/this/path/does/not/exist/at/all"; }'';
        };
      };

      isFlakePath = {
        rejectsNonExistentPath = mkTest {
          desired = false;
          outcome = isFlakePath "/this/path/does/not/exist/at/all";
          command = ''isFlakePath "/this/path/does/not/exist/at/all"'';
        };
      };
    };
  }

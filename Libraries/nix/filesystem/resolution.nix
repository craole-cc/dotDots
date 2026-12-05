{
  __,
  __defaults,
  ...
}: let
  __doc = ''
    Filesystem Flake Resolution

    Provides utilities for locating, validating, and safely evaluating Nix flakes
    from the local filesystem. This acts as the foundational data-fetching layer
    for the repository, ensuring that flake paths are correctly normalized and
    evaluated before their inputs or modules are parsed.
  '';

  functions = {
    inherit
      getFlakePath
      mkPath
      getFlake
      pathAttrs
      ;
  };
  aliases = {
    mkFilePath = mkPath;
  };

  __exports = {
    internal = functions // aliases;
    external =
      {
        inherit (functions) getFlakePath;
        getFlake' = getFlake;
      }
      // aliases;
  };

  inherit (__.attrsets.construction) optionalAttrs;
  inherit (__.attrsets.resolution) normalizePath;
  inherit (__.content.emptiness) isEmpty;
  inherit (__.debug.tracing) traceIf;
  inherit (__.filesystem.predicates) isPathLike pathExists;
  inherit (__.filesystem.traversal) importAttrs;
  inherit (__.strings.construction) concat;
  inherit (__.strings.predicates) hasSuffix;
  inherit (__.types.predicates) isPath;

  mkPath = {
    root,
    stems ? [],
  }:
    if isEmpty stems
    then root
    else root + "/${concat "/" (normalizePath stems).path}";

  # pathHasPrefix = path.hasPrefix;
  # isStorePath = path.hasStorePathPrefix;
  /**
  Resolves and validates the filesystem path to a flake directory.

  Checks if the provided path is either a directory containing a `flake.nix`
  or a direct path to a `flake.nix` file, normalising it to the parent
  directory. If an already-evaluated flake (`self`) is provided, it
  bypasses path resolution and returns the flake's `outPath`.

  # Args:
    self: An evaluated flake to extract the `outPath` from directly.
    path: A filesystem path (string or path type) to check for a flake.

  # Returns:
    The normalized directory path as a string, or `null` if invalid.
  */
  getFlakePath = {
    flake ? null,
    # host ? __defaults.schema.hosts.default or {},
    # path ? host.home,
    path,
  }: let
    pathStr =
      if isPath path
      then toString path
      else path;
    fileStr = "/flake.nix";
    result =
      if hasSuffix fileStr pathStr && pathExists pathStr
      then dirOf pathStr
      else if pathExists (pathStr + fileStr)
      then pathStr
      else null;
  in
    if (flake != null) && (flake ? outPath)
    then flake.outPath
    else traceIf (result == null) "❌ '${pathStr}' is not a valid flake path." result;

  /**
  Safely evaluates and retrieves a flake from a given path.

  Wraps `builtins.getFlake` with path normalisation and detailed error
  tracing. If an already-evaluated flake (`self`) is provided, it returns
  it immediately without attempting to load the path.

  # Args:
    self: An already evaluated flake to return directly (bypasses evaluation).
    path: The filesystem path to the flake (defaults to the outer scope's `src`).

  # Returns:
    The evaluated flake attributes, including an appended `srcPath`.
  */
  getFlake = {
    flake ? null,
    host ? __defaults.schema.hosts.default or {},
    path ? host.home,
  }: let
    normalizedPath = getFlakePath {inherit flake path;};

    derived = optionalAttrs (normalizedPath != null && builtins ? getGlake) (
      let
        inherit (builtins) getFlake;
      in
        getFlake normalizedPath
    );

    failureReason =
      if normalizedPath == null
      then "path normalisation failed"
      else if derived == null
      then "getFlake returned null"
      else if (derived._type or null) != "flake"
      then "invalid flake type: ${derived._type or "null"}"
      else "unknown";
  in
    if flake != null
    then flake
    else
      traceIf (
        (derived._type or null) != "flake"
      ) "❌ Flake load failed: ${
        toString path
      } (${failureReason})" (derived // {srcPath = path;});

  /**
  Normalize a value that may be a path, an `importAttrs` raw `{ value; stems; }`
  result, or an already-unwrapped value, into just the value.

  Lets callers accept any of the three shapes for a single argument
  (e.g. `api`) without repeating the same three-way branch at every
  call site.

  # Type
  ```nix
  pathAttrs :: path | string | { value :: a, stems :: AttrSet } | a -> a
  ```

  # Examples
  ```nix
  pathAttrs ./API/nix
  # => (importAttrs ./API/nix).value

  pathAttrs (importAttrs ./API/nix)
  # => same as above - unwraps `.value`

  pathAttrs { global = {}; hosts = {}; }
  # => { global = {}; hosts = {}; }   # passed through as-is
  ```
  */
  pathAttrs = value:
    if isPathLike value
    then (importAttrs value).value
    else value.value or value;
in
  __exports.internal
  // {
    inherit __doc;
    __rootAliases = __exports.external;
  }

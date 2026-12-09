{
  __,
  __moduleRef,
  ...
}: let
  meta = let
    doc = ''
      # Resolution [Layer 1]

      Attribute set resolution and lookup utilities.

      Provides tools for navigating nested structures, handling missing attributes
      gracefully, and resolving values from multiple potential sources.

      Functions:
      - normalizePath: normalise a string or list path into { path, reference }
      - withPath: resolve a nested attribute under a named base value
      - getAttr: required attribute lookup with error on missing
      - orDefault: attribute lookup with fallback on empty values
      - orNull: attribute lookup with fallback only on missing keys
      - byPaths: try multiple paths in order, return first match
      - nestedByPaths: resolve a target attribute under any of several parents
      - package: resolve a single package from pkgs with fallback names
      - packages: resolve a pkgs set or list of target packages
      - shellPackage: map a shell name to its nixpkgs package
      - inputPackages: build name → packages attrset from flake inputs
      - inputSource: build nixpkgs source attrset for host class
      - parseVscodeExt: parse VSCode extension identifier
      - vscodePackage: resolve a single VSCode extension
      - vscodePackages: resolve a list of VSCode extensions
      - optional: conditionally include an attribute in a merge
      - flakeAttrs: load a flake from a path
      - hostAttrs: derive current host from nixosConfigurations
      - nixpkgs: build nixpkgs source attrset for a system

      # Dependencies

      - `attrsets.access`       - attrByPath, attrValues
      - `attrsets.predicates`   - hasAttrByPath, hasAttr, isAttrs
      - `attrsets.construction` - listToAttrs, optionalAttrs
      - `content.fallback`      - firstNonEmpty
      - `debug.assertions`      - withContext
      - `debug.module`          - mkModuleDebug
      - `debug.tracing`         - addErrorContext, traceIf
      - `filesystem.resolution` - getFlakePath
      - `hardware.system`       - getSystems, getSystemOrDefault
      - `lists.predicates`      - all, elem, isList
      - `lists.access`          - elemAt, head, findFirst
      - `lists.construction`    - optionals, toList
      - `lists.transformation`  - filter
      - `strings.construction`  - concatStringsSep, optionalString, splitString, splitStringBy
      - `strings.transformation` - toLower
      - `strings.predicates`    - isString
      - `types.predicates`      - isDerivation, isNotEmpty
    '';
    functions = {
      inherit
        normalizePath
        withPath
        getAttr
        orDefault
        orNull
        byPaths
        nestedByPaths
        package
        packages
        shellPackage
        inputPackages
        inputSource
        parseVscodeExt
        vscodePackage
        vscodePackages
        optional
        flakeAttrs
        hostAttrs
        nixpkgs
        ;
    };
    #? Aliases are promoted to the library root, and also stay part of this
    #? module's namespace, which consumers inherit from.
    alias = {
      getAttrWithPath = withPath;
      normalizeAttrPath = normalizePath;
      getAttrByPaths = byPaths;
      getAttrOrDefault = orDefault;
      getAttrOrNull = orNull;
      getFlake = flakeAttrs;
      getHost = hostAttrs;
      getNestedAttrByPaths = nestedByPaths;
      getPackage = package;
      getPackages = packages;
      getPkgs = packages;
      mkPkgs = packages;
      getShellPackage = shellPackage;
      mkInputPackages = inputPackages;
      mkInputSource = inputSource;
      optionalAttr = optional;
    };
    exports = {
      local = functions // alias;
      inherit alias;
    };
  in {inherit doc exports functions;};

  inherit (__.attrsets.access) attrByPath attrValues;
  inherit (__.attrsets.predicates) hasAttrByPath;
  inherit (__.attrsets.construction) listToAttrs optionalAttrs;
  inherit (__.attrsets.predicates) hasAttr isAttrs;
  inherit (__.content.fallback) firstNonEmpty;
  inherit (__.debug.assertions) withContext;
  inherit (__.debug.module) mkModuleDebug;
  inherit (__.debug.tracing) addErrorContext traceIf;
  inherit (__.filesystem.resolution) getFlakePath;
  inherit (__.hardware.system) getSystems getSystemOrDefault;
  inherit (__.lists.predicates) all elem isList;
  inherit (__.lists.access) elemAt head findFirst;
  inherit (__.lists.construction) optionals toList;
  inherit (__.lists.transformation) filter;
  inherit (__.strings.construction) concatStringsSep optionalString splitString splitStringBy;
  inherit (__.strings.transformation) toLower;
  inherit (__.strings.predicates) isString;
  inherit (__.types.predicates) isDerivation isNotEmpty;

  debug = mkModuleDebug __moduleRef;

  /**
  Normalise an attribute path from a string or list into a structured form.

  # Input

  >`path`
  : string like "a.b.c" or list like ["a" "b" "c"]; validated as non-empty segments

  # Decisions

  - Strings are split on `.` and `/`; both separators are accepted.
  - Empty segments (e.g. "a..b" or leading/trailing separators) are rejected.
  - A list is returned as-is after validation.

  # Output

  >`{ path :: [string], reference :: string }`
  : `path` is the validated list of segments; `reference` is the dot-joined form
    (empty string if `path` is empty)

  # Caveats

  - Throws via `withContext` on invalid input with the function name and context.
  - Does not resolve the path against any attrset; use `attrByPath` or `withPath`
    for lookup.

  # Dependencies

  - `lists.predicates`     - all, isList
  - `strings.predicates`   - isString
  - `strings.construction` - splitStringBy, concatStringsSep, optionalString
  - `debug.assertions`     - withContext
  - `content.emptiness`    - isNotEmpty

  # Type
  ```nix
  normalizePath :: string | [string] -> { path :: [string], reference :: string }
  ```

  # Examples

  - `normalizePath "a.b.c"`

  ```nix
  { path = ["a" "b" "c"]; reference = "a.b.c"; }
  ```

  - `normalizePath ["a" "b" "c"]`

  ```nix
  { path = ["a" "b" "c"]; reference = "a.b.c"; }
  ```

  - `normalizePath "a/b/c"`

  ```nix
  { path = ["a" "b" "c"]; reference = "a.b.c"; }
  ```
  */
  normalizePath = path: let
    fn = {
      name = "normalizePath";
      context = "normalising attribute path";
    };

    stems =
      if isList path
      then path
      else
        assert withContext {
          inherit (fn) name context;
          assertion = isString path;
          message = "`path` must be a string or list of strings";
        };
          splitStringBy (
            _: sep:
              elem sep ["." "/"]
          )
          false
          path;

    validated = assert withContext {
      inherit (fn) name context;
      assertion = isList stems;
      message = "normalized path must be a list of path segments";
    };
    assert withContext {
      inherit (fn) name context;
      assertion = all isString stems;
      message = "each path segment must be a string";
    };
    assert withContext {
      inherit (fn) name context;
      assertion = all (stem: stem != "") stems;
      message = "path segments must not be empty";
    }; stems;
  in {
    path = validated;
    reference = optionalString (isNotEmpty validated) (concatStringsSep "." validated);
  };

  /**
  Resolve a nested attribute under a named base value.

  The `base` argument must be an attrset with `name` (string) and `value` (attrset)
  attributes. The `path` is appended to `base.name` and resolved within `base.value`.

  # Input

  >`base`
  : `{ name :: string, value :: AttrSet }`; validated for required attrs and types

  >`path`
  : optional string or list of strings to append after `base.name`; default `[]`

  # Decisions

  - `base` is validated for required `name` (non-empty string) and `value` (attrset).
  - `path` is normalised via `normalizePath`.
  - The full path is `[base.name] ++ path`, resolved with `attrByPath` against `base.value`.
  - Errors are wrapped with `addErrorContext` naming the `base.name`.

  # Output

  >`{ name :: string, path :: string, value :: a }`
  : `name` is `base.name`; `path` is the dot-joined full path; `value` is the
    resolved attribute (or `{}` if not found).

  # Caveats

  - Missing attributes yield `{}` (empty attrset) rather than throwing.
  - The `path` field in the output is the full reference including `base.name`.

  # Dependencies

  - `attrsets.access`   - attrByPath
  - `attrsets.resolution` - normalizePath (self)
  - `debug.tracing`     - addErrorContext
  - `debug.assertions`  - withContext

  # Type
  ```nix
  withPath :: {
    base :: { name :: string, value :: AttrSet };
    path :: string | [string];
  } -> { name :: string, path :: string, value :: a }
  ```

  # Examples

  - `withPath { base = { name = "foo"; value = { bar = 1; }; }; path = "bar"; }`

  ```nix
  { name = "foo"; path = "foo.bar"; value = 1; }
  ```

  - `withPath { base = { name = "foo"; value = { bar = { baz = 2; }; }; }; path = ["bar" "baz"]; }`

  ```nix
  { name = "foo"; path = "foo.bar.baz"; value = 2; }
  ```

  - Missing attribute returns empty attrset

  ```nix
  withPath { base = { name = "foo"; value = {}; }; path = "missing"; }
  # => { name = "foo"; path = "foo.missing"; value = {}; }
  ```
  */
  withPath = {
    base,
    path ? [],
  }: let
    fn = {
      name = "getAttrWithName";
      context = "resolving config reference";
    };

    validated = {
      base = assert withContext {
        inherit (fn) name context;
        assertion = isAttrs base;
        message = "`base` must be an attrset like { name, value; }";
      };
      assert withContext {
        inherit (fn) name context;
        assertion = hasAttr "name" base;
        message = "`base` is missing required attribute `name`";
      };
      assert withContext {
        inherit (fn) name context;
        assertion = hasAttr "value" base;
        message = "`base` is missing required attribute `value`";
      };
      assert withContext {
        inherit (fn) name context;
        assertion = isString base.name;
        message = "`base.name` must be a string";
      };
      assert withContext {
        inherit (fn) name context;
        assertion = base.name != "";
        message = "`base.name` must not be empty";
      };
      assert withContext {
        inherit (fn) name context;
        assertion = isAttrs base.value;
        message = "`base.value` must be an attrset";
      }; base;

      inherit
        (
          (
            assert withContext {
              inherit (fn) name context;
              assertion = isString path || isList path;
              message = "`path` must be a string or list";
            };
              normalizePath path
          )
        )
        path
        ;
    };

    inherit (validated.base) name value;
    stems = validated.path;
  in
    addErrorContext "while resolving `${name}`" {
      inherit name;
      path = (normalizePath ([name] ++ stems)).reference;
      value = attrByPath stems {} value;
    };

  /**
  Get an attribute value, throwing if the key is absent.

  Use when the key is required and absence is a programming error.
  For optional keys use `orDefault` or `orNull`.

  # Input

  >`attrs`
  : attrset to read from

  >`name`
  : attribute name to look up

  # Decisions

  - Uses `attrs.${name}` directly; throws via `debug.mkError` if missing.
  - Does not treat empty values as missing; `""`, `[]`, `{}` are returned as-is.

  # Output

  >`a`
  : the value at `attrs.name`

  # Caveats

  - Throws on missing key with a located error naming the function.
  - No validation of `attrs` shape; a non-attrset throws a builtin error.

  # Dependencies

  - `debug.module` - mkModuleDebug

  # Type
  ```nix
  getAttr :: { attrs :: AttrSet, name :: string } -> a
  ```

  # Examples

  - `getAttr { attrs = { a = "hello"; }; name = "a"; }`

  ```nix
  "hello"
  ```

  - `getAttr { attrs = { a = ""; }; name = "a"; }`

  ```nix
  ""
  ```

  - `getAttr { attrs = {}; name = "a"; }` throws

  ```nix
  error: __.attrsets.resolution.getAttr: attribute 'a' is missing
  ```
  */
  getAttr = {
    attrs,
    name,
  }:
    attrs.${
      name
    } or (throw (
      debug.mkError {
        function = "getAttr";
        message = "attribute '${name}' is missing";
      }
    ));

  /**
  Get an attribute value, falling back to `default` if missing or empty.

  Unlike `attrs.key or default`, treats empty strings, empty lists, and
  empty attrsets as absent.

  # Input

  >`attrs`
  : attrset to read from

  >`name`
  : attribute name to look up

  >`default`
  : fallback value when the attribute is missing or empty

  # Decisions

  - Emptiness is determined by `isNotEmpty` (from `types.predicates`):
    `null`, `""`, whitespace-only strings, `[]`, and `{}` are empty.
  - `0`, `false`, paths, and functions are **not** empty and are returned.
  - The key is checked with `attrs ? name` before testing emptiness.

  # Output

  >`a`
  : `attrs.name` when present and non-empty, otherwise `default`

  # Caveats

  - Whitespace-only strings count as empty.
  - `default` is not forced when the attribute is present and non-empty.

  # Dependencies

  - `types.predicates` - isNotEmpty

  # Type
  ```nix
  orDefault :: { attrs :: AttrSet, name :: string, default :: a } -> a
  ```

  # Examples

  - `orDefault { attrs = { a = "hello"; }; name = "a"; default = "fallback"; }`

  ```nix
  "hello"
  ```

  - `orDefault { attrs = { a = ""; }; name = "a"; default = "fallback"; }`

  ```nix
  "fallback"
  ```

  - `orDefault { attrs = {}; name = "a"; default = "fallback"; }`

  ```nix
  "fallback"
  ```

  - `orDefault { attrs = { a = 0; }; name = "a"; default = 42; }`

  ```nix
  0
  ```

  - `orDefault { attrs = { a = false; }; name = "a"; default = true; }`

  ```nix
  false
  ```

  - `orDefault { attrs = { a = []; }; name = "a"; default = [1 2]; }`

  ```nix
  [ 1 2 ]
  ```
  */
  orDefault = {
    attrs,
    name,
    default,
  }:
    if attrs ? ${name} && isNotEmpty attrs.${name}
    then attrs.${name}
    else default;

  /**
  Get an attribute value, falling back to `default` only if the key is absent.

  Unlike `orDefault`, preserves empty strings, empty lists, and empty attrsets.

  # Input

  >`attrs`
  : attrset to read from

  >`name`
  : attribute name to look up

  >`default`
  : fallback value when the attribute is absent

  # Decisions

  - Only `null` or a missing key triggers the fallback; `""`, `[]`, `{}` are returned.
  - Uses `attrs.${name} or default` semantics directly.

  # Output

  >`a`
  : `attrs.name` when present (even if empty), otherwise `default`

  # Caveats

  - `null` is treated as absent and yields `default`.
  - `attrs.name = null` also yields `default` (same as missing).

  # Type
  ```nix
  orNull :: { attrs :: AttrSet, name :: string, default :: a } -> a
  ```

  # Examples

  - `orNull { attrs = { a = ""; }; name = "a"; default = "fallback"; }`

  ```nix
  ""
  ```

  - `orNull { attrs = { a = []; }; name = "a"; default = [1]; }`

  ```nix
  [ ]
  ```

  - `orNull { attrs = {}; name = "a"; default = "fallback"; }`

  ```nix
  "fallback"
  ```

  - `orNull { attrs = { a = null; }; name = "a"; default = "fallback"; }`

  ```nix
  "fallback"
  ```
  */
  orNull = {
    attrs,
    name,
    default,
  }:
    attrs.${name} or default;

  /**
  Resolve an attribute by trying multiple paths in order.

  Returns the value at the first matching path, or `default` if none exist.

  # Input

  >`attrset`
  : attrset to search

  >`paths`
  : list of path lists (e.g. `[["a" "b"] ["c"]]`)

  >`default`
  : fallback when no path matches; default `{}`

  # Decisions

  - Each path is tested with `hasAttrByPath`; the first match wins.
  - The matched path is resolved with `attrByPath` against the attrset.
  - If no path matches, `default` is returned.

  # Output

  >`a`
  : value at the first matching path, or `default`

  # Caveats

  - An empty `paths` list returns `default` immediately.
  - Paths are tested in order; earlier entries have priority.

  # Dependencies

  - `attrsets.access`     - attrByPath
  - `attrsets.predicates` - hasAttrByPath
  - `lists.predicates`    - isList (via filter)
  - `types.predicates`    - isNotEmpty

  # Type
  ```nix
  byPaths :: { attrset :: AttrSet, paths :: [[string]], default :: a } -> a
  ```

  # Examples

  - `byPaths { attrset = { foo.bar = 1; baz.qux = 2; }; paths = [["missing"] ["foo" "bar"] ["baz" "qux"]]; default = null; }`

  ```nix
  1
  ```

  - `byPaths { attrset = {}; paths = [["missing"]]; default = null; }`

  ```nix
  null
  ```
  */
  byPaths = {
    attrset,
    paths,
    default ? {},
  }: let
    matched = filter (path: hasAttrByPath path attrset) paths;
  in
    if isNotEmpty matched
    then attrByPath (head matched) default attrset
    else default;

  /**
  Resolve a nested attribute under any of several possible parent names.

  # Input

  >`attrset`
  : attrset to search

  >`parents`
  : string or list of strings for parent attribute names

  >`target`
  : string or list of strings for the target attribute under the parent

  >`default`
  : fallback when no parent has the target; default `{}`

  # Decisions

  - Converts `parents` and `target` to lists via `toList`.
  - Builds paths as `[parent] ++ target` for each parent.
  - Delegates to `byPaths` with the constructed paths.

  # Output

  >`a`
  : value at the first matching parent/target combination, or `default`

  # Caveats

  - If `parents` or `target` is an empty list, no paths are tested.
  - Order of `parents` determines priority.

  # Dependencies

  - `attrsets.resolution` - byPaths
  - `lists.construction`  - toList

  # Type
  ```nix
  nestedByPaths :: { attrset :: AttrSet, parents :: string | [string], target :: string | [string], default :: a } -> a
  ```

  # Examples

  - `nestedByPaths { attrset = { zenBrowser = { homeModules = { a = 1; } }; }; parents = ["zenBrowser" "zen"]; target = "homeModules"; }`

  ```nix
  { a = 1; }
  ```

  - `nestedByPaths { attrset = {}; parents = ["a"]; target = "b"; }`

  ```nix
  { }
  ```
  */
  nestedByPaths = {
    attrset,
    parents,
    target,
    default ? {},
  }:
    byPaths {
      inherit attrset default;
      paths = map (parent: [parent] ++ toList target) (toList parents);
    };

  /**
  Resolve a package from `pkgs` by trying one or more names in order.
  If target is already a package derivation, returns it directly.

  # Input

  >`pkgs`
  : the nixpkgs attrset to search for packages

  >`target`
  : a string or list of strings representing the package name(s) to search for.
    If a list is provided, the first matching package will be returned.
    If a derivation is passed, it is returned directly.

  >`default`
  : a fallback value to return if none of the specified package names are found.
    Defaults to `null`.

  # Decisions

  - Checks `isDerivation target` first; if true, returns `target` directly.
  - Otherwise converts `target` to a list and maps each name to a single-element path.
  - Delegates to `byPaths` with `attrset = pkgs`.

  # Output

  >`Derivation | a`
  : the first matching package derivation, or `default`

  # Caveats

  - Does not validate that `pkgs` is a valid nixpkgs set.
  - Only searches top-level attributes of `pkgs`; no nested lookup.

  # Dependencies

  - `attrsets.resolution` - byPaths
  - `types.predicates`    - isDerivation
  - `lists.construction`  - toList

  # Type
  ```nix
  package :: { pkgs :: AttrSet, target :: Derivation | string | [string], default :: a } -> Derivation | a
  ```

  # Examples

  - `package { inherit pkgs; target = ["firefox-non-existent" "firefox-beta" "firefox-esr" "firefox"]; }`

  ```nix
  «derivation /nix/store/...-firefox-beta-...»
  ```

  - `package { inherit pkgs; target = "bluez"; }`

  ```nix
  «derivation /nix/store/...-bluez-...»
  ```

  - `package { inherit pkgs; target = pkgs.bluez; }`

  ```nix
  «derivation /nix/store/...-bluez-...»
  ```
  */
  package = {
    pkgs,
    target,
    default ? null,
  }:
    if isDerivation target
    then target
    else
      byPaths {
        attrset = pkgs;
        paths = map (name: [name]) (toList target);
        inherit default;
      };

  /**
  Resolve package attribute sets or individual package derivations.

  Modes:
  1. __System Package Set Resolution (when `targets` is null/omitted)__. Extracts and returns the `legacyPackages.${system}` attribute set from flake inputs or nixpkgs.

  2. __Target Package List Resolution (when `targets` is provided)__. Resolves a list of strings, preference fallback lists, or package derivations into concrete derivations.

  # Input

  `pkgs`
  : Optional nixpkgs attrset. If omitted when resolving targets, it will be automatically resolved using flake/inputs/system parameters.

  `targets`
  : Optional list of package names, fallback lists, or derivations to resolve.

  `flake` / `inputs` / `nixpkgs` / `legacyPackages` / `system`
  : Flake resolution context arguments (used to compute `pkgs` if `pkgs` is not explicitly passed).

  `priority`
  : Optional string or list of strings naming input keys (e.g., `["nixPackagesUnstable" "nixPackages"]`) to prioritise when searching for a package set.

  `default`
  : Fallback value if a target package is not found. Defaults to `null`.

  `filterNulls`
  : Optional boolean. If `true`, removes `null` values from the resolved targets list. Defaults to `false`.

  # Decisions

  - Resolves `system` via `getSystemOrDefault` from flake context.
  - Builds candidate sources from `priority`, `pkgs`, `nixpkgs`, `inputs`, `flake` in that order.
  - Finds the first candidate with a valid `legacyPackages.${system}` or `packages.${system}`.
  - If `targets` is provided, maps `package` over each target and optionally filters nulls.
  - If `targets` is null, returns the resolved `pkgs` set.

  # Output

  >`AttrSet | [Derivation]`
  : the `legacyPackages.${system}` attrset, or a list of resolved derivations

  # Caveats

  - Throws if no valid `pkgs` set can be resolved for the system.
  - The `priority` list is checked before the default candidate chain.
  - `filterNulls` only applies when `targets` is provided.

  # Dependencies

  - `attrsets.resolution`  - package, byPaths
  - `hardware.system`      - getSystemOrDefault
  - `lists.construction`   - optionals, toList
  - `lists.transformation` - filter
  - `lists.access`         - findFirst
  - `attrsets.construction` - listToAttrs
  - `attrsets.access`      - attrValues

  # Type
  ```nix
  packages :: AttrSet -> (AttrSet | [ (Derivation | a) ])
  ```

  # Examples

  - Resolving a system `pkgs` set from flake context with input priority:
  > `packages { inherit flake system; priority = [ "nixPackagesUnstable" "nixPackages" ]; }`

  - Resolving target package derivations directly from flake inputs:
  > `packages { inherit flake; system = "x86_64-linux"; targets = [ "bluez" "git" ]; }`

  - Resolving target package derivations from an explicit `pkgs` set:
  > `packages { inherit pkgs; targets = [ "bluez" ["firefox-non-existent" "firefox-beta" "firefox-esr" "firefox"] pkgs.git ]; }`

  - Filtering unresolved packages (`filterNulls`):
  > `packages { inherit pkgs; targets = [ "bluez" pkgs.git "non-existent-package" ]; filterNulls = true; }`
  */
  packages = {
    #? System package set context options
    flake ? {},
    inputs ? {},
    nixpkgs ? {},
    legacyPackages ? {},
    system ? null,
    priority ? null,
    #? Package target resolution options
    pkgs ? null,
    targets ? null,
    default ? null,
    filterNulls ? false,
  }: let
    __ctx = "attrsets.resolution.packages";

    resolved = {
      system = getSystemOrDefault {
        inherit
          flake
          inputs
          nixpkgs
          legacyPackages
          system
          ;
      };

      sources = {
        priority = optionals (priority != null) (
          map (name: inputs.${name} or (flake.inputs.${name} or (nixpkgs.${name} or null))) (toList priority)
        );

        candidate = filter (src: src != {} && src != null) (
          resolved.sources.priority
          ++ [
            pkgs
            nixpkgs
            (inputs.nixPackages or null)
            (inputs.nixPackagesUnstable or null)
            (inputs.nixpkgs or null)
            (flake.inputs.nixPackages or null)
            (flake.inputs.nixPackagesUnstable or null)
            (flake.inputs.nixpkgs or null)
            flake
          ]
        );
      };

      findPkgsSet = src:
        src.legacyPackages.${
          resolved.system
        } or (
          src.packages.${
            resolved.system
          }
            or (
            if src ? system && src.system == resolved.system
            then src
            else null
          )
        );

      pkgs =
        if pkgs != null && pkgs ? system
        then pkgs
        else
          findFirst (pkg: pkg != null)
          (throw "${__ctx}: Unable to resolve a valid pkgs set for system '${resolved.system}'")
          (map resolved.findPkgsSet resolved.sources.candidate);

      targets = map (
        target:
          package {
            inherit (resolved) pkgs;
            inherit target default;
          }
      ) (toList targets);
    };
  in
    if targets != null
    then
      if filterNulls
      then filter (pkg: pkg != null) resolved.targets
      else resolved.targets
    else resolved.pkgs;

  /**
  Map a shell name to its nixpkgs package.

  Falls back to `pkgs.bashInteractive` for unknown names.

  # Input

  >`pkgs`
  : nixpkgs attrset

  >`name`
  : shell name (one of "bash", "fish", "nushell", "powershell", "zsh")

  # Decisions

  - Uses a fixed attrset mapping known names to packages.
  - Unknown names fall back to `pkgs.bashInteractive`.

  # Output

  >`Derivation`
  : the package derivation for the shell

  # Caveats

  - Case-sensitive match on `name`.
  - The fallback is always `bashInteractive`, not the system default shell.

  # Type
  ```nix
  shellPackage :: { pkgs :: AttrSet, name :: string } -> Derivation
  ```

  # Examples

  - `shellPackage { inherit pkgs; name = "zsh"; }`

  ```nix
  «derivation /nix/store/...-zsh-...»
  ```

  - `shellPackage { inherit pkgs; name = "unknown"; }`

  ```nix
  «derivation /nix/store/...-bash-interactive-...»
  ```
  */
  shellPackage = {
    pkgs,
    name,
  }:
    {
      "bash" = pkgs.bashInteractive;
      "fish" = pkgs.fish;
      "nushell" = pkgs.nushell;
      "powershell" = pkgs.powershell;
      "zsh" = pkgs.zsh;
    }
    .${
      name
    } or pkgs.bashInteractive;

  /**
  Build a name → packages attrset by resolving `inputs.<name>.<attr>` for
  each name in `names`.

  # Input

  >`inputs`
  : flake inputs attrset

  >`attrs`
  : attribute name to read from each input (e.g. "packages")

  >`names`
  : list of input names to process

  # Decisions

  - Maps over `names`, reading `inputs.${name}.${attrs}` for each.
  - Missing or null values become empty attrsets `{}`.
  - Results are combined with `listToAttrs` into a single attrset keyed by `name`.

  # Output

  >`AttrSet`
  : `{ name = inputs.name.attrs or {}; ... }`

  # Dependencies

  - `attrsets.construction` - listToAttrs

  # Type
  ```nix
  inputPackages :: { inputs :: AttrSet, attrs :: string, names :: [string] } -> AttrSet
  ```

  # Examples

  - `inputPackages { inputs = { nixpkgs = { packages = { hello = "..."; }; }; }; attrs = "packages"; names = ["nixpkgs"]; }`

  ```nix
  { nixpkgs = { hello = "..."; }; }
  ```
  */
  inputPackages = {
    inputs,
    attrs,
    names,
  }:
    listToAttrs (
      map (name: {
        inherit name;
        value = inputs.${name}.${attrs} or {};
      })
      names
    );

  /**
  Parse a VSCode extension identifier into { publisher, name }.

  Accepts either "publisher.name" string or { publisher; name; } attrset.
  Both fields are normalized to lowercase, which is the canonical form the
  extension catalogues (`pkgs.vscode-extensions`, `nix-vscode-extensions`'s
  `vscode-marketplace`) store them under. The marketplace itself is
  case-insensitive, so this is a normalisation step, not a rejection.

  # Input

  >`entry`
  : string like "publisher.name" or attrset `{ publisher, name }`

  # Decisions

  - Strings are split on `.`; exactly two parts are expected.
  - Attrsets must have both `publisher` and `name` attributes.
  - Both fields are lowercased via `toLower`.
  - Invalid input is returned as-is (no validation error).

  # Output

  >`{ publisher :: string, name :: string }`
  : canonical lowercased identifier

  # Dependencies

  - `strings.construction`  - splitString
  - `lists.access`          - elemAt
  - `strings.transformation` - toLower
  - `attrsets.predicates`   - hasAttr
  - `types.predicates`      - isAttrs
  - `strings.predicates`    - isString

  # Type
  ```nix
  parseVscodeExt :: string | { publisher :: string, name :: string }
                -> { publisher :: string, name :: string }
  ```

  # Examples

  - `parseVscodeExt "ms-python.python"`

  ```nix
  { publisher = "ms-python"; name = "python"; }
  ```

  - `parseVscodeExt { publisher = "MS-Python"; name = "Python"; }`

  ```nix
  { publisher = "ms-python"; name = "python"; }
  ```

  - `parseVscodeExt "invalid"` (no dot)

  ```nix
  "invalid"
  ```
  */
  parseVscodeExt = entry: let
    normalize = publisher: name: {
      publisher = toLower publisher;
      name = toLower name;
    };
  in
    if isString entry
    then let
      parts = splitString "." entry;
    in
      normalize (elemAt parts 0) (elemAt parts 1)
    else if isAttrs entry && hasAttr "publisher" entry && hasAttr "name" entry
    then normalize entry.publisher entry.name
    else entry;

  /**
  Resolve a single VSCode extension, trying nixpkgs first then marketplace.

  # Input

  >`pkgs`
  : nixpkgs attrset (for `vscode-extensions`)

  >`inputs`
  : flake inputs attrset (for `nix-vscode-extensions`)

  >`system`
  : target system; defaults to `pkgs.stdenv.hostPlatform.system`

  >`entry`
  : extension identifier (string or `{ publisher, name }`)

  >`default`
  : fallback when not found; defaults to `null`

  # Decisions

  - Parses `entry` via `parseVscodeExt` to canonical lowercased form.
  - Retains original casing for fallback lookup if it differs.
  - Searches paths in order:
    1. `pkgs.vscode-extensions.publisher.name`
    2. `inputs.nix-vscode-extensions.extensions.${system}.vscode-marketplace.publisher.name`
    3. (fallback) same paths with original casing
  - Delegates to `byPaths` for the search.

  # Output

  >`Derivation | a`
  : the extension derivation, or `default`

  # Caveats

  - Requires `inputs.nix-vscode-extensions.extensions.${system}.vscode-marketplace` for marketplace.
  - Only attempts raw-casing fallback when it differs from canonical form.

  # Dependencies

  - `attrsets.resolution` - byPaths, parseVscodeExt
  - `attrsets.construction` - optionalAttrs
  - `attrsets.predicates` - hasAttrByPath
  - `strings.construction` - splitString
  - `lists.access` - elemAt

  # Type
  ```nix
  vscodePackage :: {
    pkgs    :: AttrSet,
    inputs  :: AttrSet,
    system  :: string,
    entry   :: string | { publisher :: string, name :: string },
    default :: a?
  } -> Derivation | a
  ```

  # Examples

  - `vscodePackage { inherit pkgs inputs system; entry = "ms-python.python"; }`

  ```nix
  «derivation /nix/store/...-vscode-extension-ms-python-python-...»
  ```
  */
  vscodePackage = {
    pkgs,
    inputs,
    system ? pkgs.stdenv.hostPlatform.system,
    entry,
    default ? null,
  }: let
    ext = parseVscodeExt entry;

    # Retain raw casing so we can fall back to catalogues that preserve
    # marketplace casing.
    raw =
      if isString entry
      then let
        parts = splitString "." entry;
      in {
        publisher = elemAt parts 0;
        name = elemAt parts 1;
      }
      else ext;

    # Only worth attempting the raw-cased fallback when it differs from the
    # canonical form — otherwise it's duplicate work `byPaths` would
    # short-circuit on anyway.
    needsFallback = raw.publisher != ext.publisher || raw.name != ext.name;
  in
    byPaths {
      attrset =
        {nixpkgs = pkgs.vscode-extensions;}
        // optionalAttrs
        (
          inputs ? nix-vscode-extensions
          && inputs.nix-vscode-extensions ? extensions
          && hasAttrByPath [system "vscode-marketplace"] inputs.nix-vscode-extensions.extensions
        )
        {
          market =
            inputs.nix-vscode-extensions.extensions.${system}.vscode-marketplace;
        };
      paths =
        [
          ["nixpkgs" ext.publisher ext.name]
          ["market" ext.publisher ext.name]
        ]
        ++ (
          if needsFallback
          then [
            ["nixpkgs" raw.publisher raw.name]
            ["market" raw.publisher raw.name]
          ]
          else []
        );
      inherit default;
    };

  /**
  Resolve a list of VSCode extensions, silently dropping any not found.

  # Input

  >`pkgs`
  : nixpkgs attrset

  >`inputs`
  : flake inputs attrset

  >`system`
  : target system; defaults to `pkgs.stdenv.hostPlatform.system`

  >`entries`
  : list of extension identifiers (strings or `{ publisher, name }`)

  # Decisions

  - Maps `vscodePackage` over `entries` with shared `pkgs`, `inputs`, `system`.
  - Filters out `null` results (not found extensions).

  # Output

  >`[Derivation]`
  : list of resolved extension derivations

  # Caveats

  - Missing extensions are silently dropped; no error or warning.
  - Order of results matches order of `entries`.

  # Dependencies

  - `attrsets.resolution` - vscodePackage
  - `lists.transformation` - filter, map

  # Type
  ```nix
  vscodePackages :: {
    pkgs   :: AttrSet,
    inputs :: AttrSet,
    system :: string?,
    entries :: [string | { publisher :: string, name :: string }]
  } -> [Derivation]
  ```

  # Examples

  - `vscodePackages { inherit pkgs inputs system; entries = ["ms-python.python" "rust-lang.rust"]; }`

  ```nix
  [ «derivation ...» «derivation ...» ]
  ```
  */
  vscodePackages = {
    pkgs,
    inputs,
    system ? pkgs.stdenv.hostPlatform.system,
    entries,
  }:
    filter (x: x != null) (
      map
      (entry: vscodePackage {inherit pkgs inputs system entry;})
      entries
    );

  /**
  Conditionally include a single attribute in an attrset merge.

  Returns `{ name = attrs.name; }` if the attribute exists and is non-empty,
  otherwise `{}`.

  # Input

  >`attrs`
  : attrset to read from

  >`name`
  : attribute name to conditionally include

  # Decisions

  - Uses `attrs ? name` and `isNotEmpty attrs.${name}` to decide inclusion.
  - Non-empty check follows `isNotEmpty` rules (empty string/list/attrset = empty).

  # Output

  >`AttrSet`
  : `{ name = value; }` if present and non-empty, else `{}`

  # Caveats

  - Whitespace-only strings count as empty and are excluded.
  - Useful in merge chains: `{ ... } // optional { attrs = config; name = "foo"; }`

  # Dependencies

  - `types.predicates` - isNotEmpty

  # Type
  ```nix
  optional :: { attrs :: AttrSet, name :: string } -> AttrSet
  ```

  # Examples

  - `{ inherit foo bar; } // optional { attrs = { baz = "yes"; }; name = "baz"; }`

  ```nix
  { baz = "yes"; }
  ```

  - `optional { attrs = {}; name = "baz"; }`

  ```nix
  { }
  ```

  - `optional { attrs = { baz = ""; }; name = "baz"; }`

  ```nix
  { }
  ```
  */
  optional = {
    attrs,
    name,
  }:
    if attrs ? ${name} && isNotEmpty attrs.${name}
    then {${name} = attrs.${name};}
    else {};

  /**
  Load a flake from a path, with optional self fallback.

  # Input

  >`flake`
  : optional flake attrset; used if non-empty, otherwise `self` is used

  >`self`
  : optional self flake; default `{}`

  >`path`
  : path to the flake directory (required)

  # Decisions

  - Normalises `path` via `getFlakePath` using `flake` or `self` as the flake context.
  - If `self` is non-empty, returns `self` directly (early exit).
  - Otherwise attempts `builtins.getFlake` on the normalised path.
  - On failure, traces a warning and returns the derived value with `srcPath`.

  # Output

  >`AttrSet`
  : the loaded flake, or `self` if provided, with `srcPath` added

  # Caveats

  - If `builtins.getFlake` is unavailable, returns `null` with trace.
  - The trace message includes the failure reason (path, getFlake null, invalid type).

  # Dependencies

  - `filesystem.resolution` - getFlakePath
  - `attrsets.construction` - optionalAttrs
  - `debug.tracing` - traceIf

  # Type
  ```nix
  flakeAttrs :: { flake :: AttrSet?, self :: AttrSet?, path :: Path } -> AttrSet
  ```

  # Examples

  - `flakeAttrs { self = self; path = ./.; }` (when self is non-empty)

  ```nix
  self
  ```

  - `flakeAttrs { flake = inputs.nixpkgs; path = ./.; }` (loads from path)

  ```nix
  { ...flake attrs...; srcPath = ./.; }
  ```
  */
  flakeAttrs = {
    flake ? {},
    self ? {},
    path,
  }: let
    normalizedPath = getFlakePath {
      inherit path;
      flake =
        if isNotEmpty flake
        then flake
        else self;
    };
    derived = optionalAttrs (normalizedPath != null) (
      if builtins ? getFlake
      then let
        inherit (builtins) getFlake;
      in
        getFlake normalizedPath
      else null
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
    if self != {}
    then self
    else
      traceIf (
        (derived._type or null) != "flake"
      ) "❌ Flake load failed: ${toString path} (${failureReason})" (derived // {srcPath = path;});

  /**
  Derive current host attributes from nixosConfigurations.

  # Input

  >`self`
  : optional self flake; default `{}`

  >`path`
  : optional path for flake loading; default `null`

  >`hosts`
  : attrset of host configurations; default `{}`

  >`flake`
  : optional flake attrset; default `{}`

  >`nixosConfigurations`
  : explicit nixosConfigurations; default `{}`

  >`system`
  : optional system to match; default `null` (uses `getSystems`)

  # Decisions

  - If `nixosConfigurations` is empty, loads from `flake` or via `flakeAttrs`.
  - Finds the configuration whose `config.nixpkgs.hostPlatform.system` matches
    the target system (from `system` arg or `getSystems {inherit hosts;}`).
  - Returns the matched host config with `name` added from `config.networking.hostName`.

  # Output

  >`AttrSet`
  : the host configuration with `name` attribute

  # Caveats

  - Traces a warning if the derived config's `class` is not "nixos".
  - Requires `builtins.getFlake` for flake loading when `nixosConfigurations` is empty.

  # Dependencies

  - `attrsets.resolution` - flakeAttrs
  - `attrsets.access` - attrValues
  - `hardware.system` - getSystems, getSystemOrDefault
  - `lists.access` - findFirst
  - `debug.tracing` - traceIf

  # Type
  ```nix
  hostAttrs :: { self :: AttrSet?, path :: Path?, hosts :: AttrSet?, flake :: AttrSet?, nixosConfigurations :: AttrSet?, system :: string? } -> AttrSet
  ```

  # Examples

  - `hostAttrs { nixosConfigurations = { myHost = { config = { nixpkgs.hostPlatform.system = "x86_64-linux"; networking.hostName = "myHost"; }; }; }; }`

  ```nix
  { config = {...}; name = "myHost"; class = "nixos"; ... }
  ```
  */
  hostAttrs = {
    self ? {},
    path ? null,
    hosts ? {},
    flake ? {},
    nixosConfigurations ? {},
    system ? null,
  }: let
    derived =
      findFirst
      (
        hostConfig:
          (hostConfig.config.nixpkgs.hostPlatform.system or null)
          == (
            if system != null
            then system
            else (getSystems {inherit hosts;}).system
          )
      )
      null
      (
        attrValues (
          if nixosConfigurations != {}
          then nixosConfigurations
          else (flake.nixosConfigurations or
            (flakeAttrs {inherit self path;}).nixosConfigurations or {})
        )
      );
  in
    traceIf ((derived.class or null) != "nixos") "❌ Failed to derive current host" (
      derived // {name = derived.config.networking.hostName;}
    );

  /**
  Build the `nixpkgs` source attribute appropriate for the host class.

  Darwin uses `source`; NixOS uses `flake.source`. Resolves `root` from
  `inputs.nixpkgs` when not explicitly provided.

  # Input

  >`host`
  : host attrset with optional `class` attribute; default `"nixos"`

  >`root`
  : optional explicit nixpkgs root

  >`inputs`
  : flake inputs attrset; default `{}`

  >`...`
  : additional args ignored

  # Decisions

  - Picks `root` from explicit arg, then `inputs.nixpkgs`.
  - If `host.class == "darwin"`, returns `{ source = root; }`.
  - Otherwise returns `{ flake.source = root; }`.

  # Output

  >`AttrSet`
  : either `{ source = ... }` or `{ flake.source = ... }`

  # Dependencies

  - `content.fallback` - firstNonEmpty

  # Type
  ```nix
  inputSource :: { host? :: AttrSet, root? :: any, inputs? :: AttrSet } -> AttrSet
  ```

  # Examples

  - `inputSource { host = { class = "darwin"; }; inputs.nixpkgs = nixpkgs; }`

  ```nix
  { source = nixpkgs; }
  ```

  - `inputSource { inputs.nixpkgs = nixpkgs; }`

  ```nix
  { flake.source = nixpkgs; }
  ```
  */
  inputSource = {
    host ? {},
    root ? null,
    inputs ? {},
    ...
  }: let
    root' = firstNonEmpty [
      root
      (inputs.nixpkgs or null)
    ];
  in
    if (host.class or "nixos") == "darwin"
    then {source = root';}
    else {flake.source = root';};

  /**
  Build the `nixpkgs` source attribute for a given system and config.

  Combines host platform, config, overlays, and the nixpkgs flake source
  based on host class (Darwin vs NixOS).

  # Input

  >`system`
  : target system string

  >`config`
  : nixpkgs config attrset

  >`overlays`
  : list of nixpkgs overlays

  >`inputs`
  : flake inputs containing `nixpkgs`

  >`host`
  : host attrset with optional `class`; default `{}` (treated as NixOS)

  >`...`
  : additional args ignored

  # Decisions

  - Sets `hostPlatform = system` and inherits `config` and `overlays`.
  - Applies the same host-class rule as `inputSource`: Darwin gets `source`, NixOS gets `flake.source`.
  - Uses `inputs.nixpkgs.outPath` as the nixpkgs root.

  # Output

  >`AttrSet`
  : nixpkgs arguments with source attribute

  # Dependencies

  - `attrsets.resolution` - inputSource

  # Type
  ```nix
  nixpkgs :: { system :: string, config :: AttrSet, overlays :: [AttrSet], inputs :: AttrSet, host :: AttrSet? } -> AttrSet
  ```

  # Examples

  - `nixpkgs { system = "x86_64-linux"; config = {}; overlays = []; inputs.nixpkgs.outPath = "/nix/store/...-nixpkgs"; }`

  ```nix
  { hostPlatform = "x86_64-linux"; config = {}; overlays = []; flake.source = "/nix/store/...-nixpkgs"; }
  ```

  - `nixpkgs { system = "aarch64-darwin"; config = {}; overlays = []; host = { class = "darwin"; }; inputs.nixpkgs.outPath = "/nix/store/...-nixpkgs"; }`

  ```nix
  { hostPlatform = "aarch64-darwin"; config = {}; overlays = []; source = "/nix/store/...-nixpkgs"; }
  ```
  */
  nixpkgs = {
    system,
    config,
    overlays,
    inputs,
    host ? {},
    ...
  }:
    {
      hostPlatform = system;
      inherit config overlays;
    }
    // (
      with inputs.nixpkgs; (
        if (host.class or "nixos") == "darwin"
        then {source = outPath;}
        else {flake.source = outPath;}
      )
    );
in
  meta.exports.local
  // {
    __docs = meta.doc;
    __rootAliases = meta.exports.alias;
    __tests = let
      inherit (__.debug.assertions) mkTest mkTest';
      inherit (__.debug.runners) runTests;
      inherit (__.debug.tracing) tryEval;
    in
      runTests {
        getAttr = {
          returnsValueWhenPresent = mkTest {
            desired = "hello";
            outcome = getAttr {
              attrs = {a = "hello";};
              name = "a";
            };
            command = ''getAttr { attrs = { a = "hello"; }; name = "a"; }'';
          };
          preservesEmptyString = mkTest {
            desired = "";
            outcome = getAttr {
              attrs = {a = "";};
              name = "a";
            };
            command = ''getAttr { attrs = { a = ""; }; name = "a"; }'';
          };
          throwsWhenMissing = mkTest {
            desired = {
              success = false;
              value = false;
            };
            outcome = tryEval (getAttr {
              attrs = {};
              name = "a";
            });
            command = ''builtins.tryEval (getAttr { attrs = {}; name = "a"; })'';
          };
        };

        orDefault = {
          returnsValueWhenPresent = mkTest {
            desired = "hello";
            outcome = orDefault {
              attrs = {a = "hello";};
              name = "a";
              default = "fallback";
            };
            command = ''orDefault { attrs = { a = "hello"; }; name = "a"; default = "fallback"; }'';
          };
          fallsBackOnEmptyString = mkTest {
            desired = "fallback";
            outcome = orDefault {
              attrs = {a = "";};
              name = "a";
              default = "fallback";
            };
            command = ''orDefault { attrs = { a = ""; }; name = "a"; default = "fallback"; }'';
          };
          fallsBackOnMissing = mkTest {
            desired = "fallback";
            outcome = orDefault {
              attrs = {};
              name = "a";
              default = "fallback";
            };
            command = ''orDefault { attrs = {}; name = "a"; default = "fallback"; }'';
          };
          preservesZero = mkTest' 0 (orDefault {
            attrs = {a = 0;};
            name = "a";
            default = 42;
          });
          preservesFalse = mkTest' false (orDefault {
            attrs = {a = false;};
            name = "a";
            default = true;
          });
          fallsBackOnEmpty = mkTest' [1 2] (orDefault {
            attrs = {a = [];};
            name = "a";
            default = [1 2];
          });
        };

        orNull = {
          preservesEmptyString = mkTest {
            desired = "";
            outcome = orNull {
              attrs = {a = "";};
              name = "a";
              default = "fallback";
            };
            command = ''orNull { attrs = { a = ""; }; name = "a"; default = "fallback"; }'';
          };
          preservesEmptyList = mkTest {
            desired = [];
            outcome = orNull {
              attrs = {a = [];};
              name = "a";
              default = [1];
            };
            command = ''orNull { attrs = { a = []; }; name = "a"; default = [1]; }'';
          };
          fallsBackOnMissing = mkTest {
            desired = "fallback";
            outcome = orNull {
              attrs = {};
              name = "a";
              default = "fallback";
            };
            command = ''orNull { attrs = {}; name = "a"; default = "fallback"; }'';
          };
          preservesNull = mkTest' null (orNull {
            attrs = {a = null;};
            name = "a";
            default = "fallback";
          });
        };

        optional = {
          includesWhenPresent = mkTest {
            desired = {baz = "yes";};
            outcome = optional {
              attrs = {baz = "yes";};
              name = "baz";
            };
            command = ''optional { attrs = { baz = "yes"; }; name = "baz"; }'';
          };
          excludesWhenMissing = mkTest' {} (optional {
            attrs = {};
            name = "baz";
          });
          excludesWhenEmpty = mkTest' {} (optional {
            attrs = {baz = "";};
            name = "baz";
          });
        };

        byPaths = {
          returnsFirstMatch = mkTest {
            desired = 1;
            outcome = byPaths {
              attrset = {
                foo.bar = 1;
                baz.qux = 2;
              };
              paths = [["missing"] ["foo" "bar"] ["baz" "qux"]];
              default = null;
            };
            command = "byPaths: first match is foo.bar";
          };
          fallsBackToDefault = mkTest' null (byPaths {
            attrset = {};
            paths = [["missing"]];
            default = null;
          });
        };
        nixpkgs = {
          buildsDarwinSource = mkTest {
            desired = {
              hostPlatform = "aarch64-darwin";
              config = {};
              overlays = [];
              source = "/nix/store/nixpkgs";
            };
            outcome = nixpkgs {
              system = "aarch64-darwin";
              config = {};
              overlays = [];
              inputs = {nixpkgs = {outPath = "/nix/store/nixpkgs";};};
              host = {class = "darwin";};
            };
            command = "nixpkgs: darwin uses source";
          };
          buildsNixosFlakeSource = mkTest {
            desired = {
              hostPlatform = "x86_64-linux";
              config = {};
              overlays = [];
              flake = {source = "/nix/store/nixpkgs";};
            };
            outcome = nixpkgs {
              system = "x86_64-linux";
              config = {};
              overlays = [];
              inputs = {nixpkgs = {outPath = "/nix/store/nixpkgs";};};
            };
            command = "nixpkgs: nixos uses flake.source (default host)";
          };
        };
      };
  }

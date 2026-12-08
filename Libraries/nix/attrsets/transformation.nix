{
  __,
  __moduleRef,
  ...
}: let
  meta = let
    doc = ''
      # Transformation [Layer 1]

      Build environment variable lists or attrsets from option sets, and
      remove attributes whose value is null.

      - `asEnvVars`: transform a list of option sets into a list or attrset
        of env vars
      - `removeNulls`: remove attributes whose value is null

      # Dependencies

      - `attrsets.construction`   - listToAttrs
      - `attrsets.transformation` - filterAttrs
      - `debug.module`            - mkFn, mkModuleDebug
      - `debug.tracing`           - id
      - `strings.access`          - getEnv
      - `strings.construction`    - asString
      - `strings.transformation` - toUpper
      - `types.predicates`        - isList
    '';
    functions = {
      inherit
        asEnvVars
        removeNulls
        ;
    };
    exports = {
      local = functions;
      alias = {
        inherit asEnvVars;
      };
    };
  in {inherit doc exports functions;};

  inherit (__.attrsets.construction) listToAttrs;
  inherit (__.debug.module) mkFn mkModuleDebug;
  inherit (__.debug.tracing) id;
  inherit (__.strings.access) getEnv;
  inherit (__.attrsets.transformation) filterAttrs;
  inherit (__.strings.construction) asString;
  inherit (__.strings.transformation) toUpper;
  inherit (__.types.predicates) isList;

  debug = mkModuleDebug __moduleRef;

  /**
  Create a single name-value environment pair, checking getEnv for live
  overrides.

  Private helper used by `asEnvVars`.

  # Input

  >`name`
  : the env var name; passed through `asString`

  >`value`
  : explicit override; when not null it wins over the env and default

  >`default`
  : fallback value when there is no explicit value and no live override

  >`uppercase`
  : when true (default), the key is uppercased with `toUpper`

  >`fn`
  : optional key transform; when set it replaces `uppercase` and `id`

  # Decisions

  - The key is `transformKey (asString name)`, where transformKey is `fn`
    when `fn` is set, else `toUpper` when `uppercase`, else `id`.
  - A live env value for the key is used only when the explicit value is null
    and the existing value is not null and not the empty string.
  - The returned pair carries the transformed key as `name` and the
    resolved value as `value`.

  # Output

  >`{ name :: string, value :: string }`
  : the pair; value is always a string due to `asString` coercion

  # Caveats

  - The explicit `value` takes precedence over a live env override.
  - A live env value that is null or the empty string is ignored; `default`
    is used instead.
  - `default` is only used when there is no explicit value and no live
    override.

  # Dependencies

  - `strings.access` - getEnv
  - `strings.construction` - asString
  - `strings.transformation` - toUpper
  - `debug.tracing` - id

  # Type
  ```nix
  asEnvVar :: Input -> { name :: string, value :: string }

  Input = {
    name :: string;
    value :: a;    # optional, default null
    default :: a;  # optional, default ""
    uppercase :: bool;  # optional, default true
    fn :: (string -> string) | null;  # optional, default null
  }
  ```

  # Examples

  - `asEnvVar { name = "foo"; uppercase = false; default = "bar"; }`

  ```nix
  { name = "foo"; value = "bar"; }
  ```

  - `asEnvVar { name = "foo"; value = "x"; }` (explicit value wins)

  ```nix
  { name = "FOO"; value = "x"; }
  ```

  - `asEnvVar { name = "foo"; default = "bar"; }` with `FOO=live_override` in the environment

  ```nix
  { name = "FOO"; value = "live_override"; }
  ```
  */
  asEnvVar = {
    name,
    value ? null,
    default ? "",
    uppercase ? true,
    fn ? null,
  }: let
    transformKey =
      if fn != null
      then fn
      else if uppercase
      then toUpper
      else id;

    key = transformKey (asString name);
    existing = getEnv key;
    explicit = value;
    fallback = default;
  in {
    name = key;
    value = asString (
      if explicit != null
      then explicit
      else if existing != "" && existing != null
      then existing
      else fallback
    );
  };

  /**
  Transform a list of option sets into a list or attribute set of env
  vars.

  # Input

  >`vars`
  : the option sets; must be a list

  >`type`
  : `"list"` (default) or `"set"`

  >`uppercase`
  : when true (default), the key is uppercased with `toUpper`

  >`fn`
  : optional key transform; when set it replaces `uppercase` and `id`

  # Decisions

  - `vars` must be a list; otherwise a located error is thrown.
  - Each entry is merged over `{ uppercase, fn }`, so an entry can override
    `uppercase` or `fn` and provide `name`, `value`, or `default`.
  - Each entry becomes a pair `{ name, value }` via `asEnvVar`.
  - When `type` is `"set"`, the pairs are combined with `listToAttrs`;
    otherwise the list of pairs is returned.

  # Output

  >`[ { name :: string, value :: string } ] | AttrSet`
  : the pairs, or the attrset when `type` is `"set"`; values are always
    strings due to `asString` coercion

  # Caveats

  - `vars` is required; there is no default.
  - When `type` is `"set"`, duplicate names collapse; `listToAttrs` keeps
    the first value.

  # Dependencies

  - `attrsets.construction` - listToAttrs
  - `types.predicates` - isList
  - `debug.module` - mkFn

  # Type
  ```nix
  asEnvVars :: Input -> [ { name :: string, value :: string } ] | AttrSet

  Input = {
    vars      :: [AttrSet];
    type      :: "list" | "set";  # optional, default "list"
    uppercase :: bool;  # optional, default true
    fn        :: (string -> string) | null;  # optional, default null
  }
  ```

  # Examples

  - `asEnvVars { vars = [ { name = "NON_EXISTENT_VAR"; default = "/fallback/path"; } ]; }`

  ```nix
  [ { name = "NON_EXISTENT_VAR"; value = "/fallback/path"; } ]
  ```

  - `asEnvVars { type = "set"; vars = [ { name = "user_home"; default = "/fallback/home"; uppercase = true; } { name = "dots_top"; default = "_"; uppercase = true; } ]; }`

  ```nix
  { DOTS_TOP = "_"; USER_HOME = "/fallback/home"; }
  ```
  */
  asEnvVars = {
    vars,
    type ? "list",
    uppercase ? true,
    fn ? null,
  }:
    if !isList vars
    then
      throw (
        debug.withLoc {
          function = mkFn {
            name = "asEnvVars";
            fn = asEnvVars;
          };
          message = "vars must be a list";
          input = vars;
        }
      )
    else let
      pairs = map (env: asEnvVar ({inherit uppercase fn;} // env)) vars;
    in
      if type == "set"
      then listToAttrs pairs
      else pairs;

  /**
  Remove all attributes whose value is `null`.

  # Input

  >`attrs`
  : source attrset

  # Decisions

  - Every attribute whose value is null is removed.
  - Every other attribute is kept, with its value untouched.

  # Output

  >`AttrSet`
  : `attrs` without its null-valued entries

  # Caveats

  - This is a null filter, not an emptiness filter; `""`, `[]`, and `{}`
    are kept.
  - Shallow only; nulls nested inside attrsets survive.

  # Dependencies

  - `attrsets.transformation` - filterAttrs

  # Type
  ```nix
  removeNulls :: AttrSet -> AttrSet
  ```

  # Examples

  - `removeNulls { a = 1; b = null; c = "foo"; }`

  ```nix
  { a = 1; c = "foo"; }
  ```
  */
  removeNulls = filterAttrs (_: value: value != null);
in
  meta.exports.local
  // {
    __docs = meta.doc;
    __rootAliases = meta.exports.alias;
    __tests = let
      inherit (__.debug.assertions) mkTest;
      inherit (__.debug.runners) runTests;
    in
      runTests {
        asEnvVars = {
          defaultFallback = mkTest {
            desired = [
              {
                name = "NON_EXISTENT_VAR";
                value = "/fallback/path";
              }
            ];
            command = ''
              asEnvVars {
                vars = [ { name = "NON_EXISTENT_VAR"; default = "/fallback/path"; } ];
              }
            '';
            outcome = asEnvVars {
              vars = [
                {
                  name = "NON_EXISTENT_VAR";
                  default = "/fallback/path";
                }
              ];
            };
          };

          asSet = mkTest {
            desired = {
              USER_HOME = "/fallback/home";
              DOTS_TOP = "_";
            };
            command = ''
              asEnvVars {
                type = "set";
                vars = [
                  { name = "user_home"; default = "/fallback/home"; uppercase = true; }
                  { name = "dots_top"; default = "_"; uppercase = true; }
                ];
              }
            '';
            outcome = asEnvVars {
              type = "set";
              vars = [
                {
                  name = "user_home";
                  default = "/fallback/home";
                  uppercase = true;
                }
                {
                  name = "dots_top";
                  default = "_";
                  uppercase = true;
                }
              ];
            };
          };
        };
      };
  }

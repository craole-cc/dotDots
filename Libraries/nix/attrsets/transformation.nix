{
  __moduleRef,
  __,
  ...
}: let
  inherit (__.attrsets.construction) listToAttrs;
  inherit (__.debug.assertions) mkTest;
  inherit (__.debug.module) mkModuleDebug mkFn;
  inherit (__.debug.runners) runTests;
  inherit (__.debug.tracing) id;
  inherit (__.strings.access) getEnv;
  inherit (__.attrsets.transformation) filterAttrs;
  inherit (__.strings.construction) asString;
  inherit (__.strings.transformation) toUpper;
  inherit (__.types.predicates) isList;

  __debug = mkModuleDebug __moduleRef;

  /**
    Create a single name-value environment pair, checking getEnv for live overrides.
    Private helper used by asEnvVars.

    # Type
  ```nix
    asEnvVar :: { name :: string, default :: a, uppercase :: bool, fn :: (string -> string) } -> { name :: string, value :: a }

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
    Transform a list of option sets into a list or attribute set of environment variables.

    # Type

  ```nix
    asEnvVars :: { vars :: [ AttrSet ], type :: "list" | "set" } -> [ { name :: string, value :: a } ] | AttrSet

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
        __debug.withLoc {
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

  # Type
  - `removeNulls` :: AttrSet -> AttrSet

  # Examples
  ```nix
  removeNulls { a = 1; b = null; c = "foo"; }
  => { a = 1; c = "foo"; }
  ```
  */
  removeNulls = filterAttrs (_: value: value != null);
in {
  inherit asEnvVars removeNulls;

  __rootAliases = {inherit asEnvVars;};

  __tests = runTests {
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
          HOME = "/fallback/home";
          DOTS_TOP = "_";
        };
        command = ''
          asEnvVars {
            type = "set";
            vars = [
              { name = "home"; default = "/fallback/home"; uppercase = true; }
              { name = "dots_top"; default = "_"; uppercase = true; }
            ];
          }
        '';
        outcome = asEnvVars {
          type = "set";
          vars = [
            {
              name = "home";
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

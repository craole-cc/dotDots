{
  __,
  __moduleRef,
  ...
}: let
  meta = let
    doc = ''
      # Generators [Layer 1]

      Attribute-set value wrappers with metadata for configuration management.

      - `lock`: wrap each value with a custom status string
      - `locked`: convenience wrapper with "locked" status
      - `managed`: convenience wrapper with "managed" status

      # Dependencies

      - `attrsets.transformation` - mapAttrs
      - `types.predicates`        - isAttrs, isString, typeOf
    '';
    functions = {
      inherit lock locked managed;
    };
    exports = {
      local = functions;
      alias = {
        lockAttrs = lock;
        makeLockedAttrs = locked;
        makeManagedAttrs = managed;
      };
    };
  in {inherit doc exports functions;};

  inherit (__.attrsets.transformation) mapAttrs;
  inherit (__.debug.assertions) mkTest mkThrows;
  inherit (__.debug.runners) runTests;
  inherit (__.types.predicates) isAttrs isString typeOf;

  /**
  Lock attribute values with a custom status.

  # Input

  >`status`
  : string describing the lock state; validated with `isString`

  >`attrs`
  : attribute set to wrap; validated with `isAttrs`

  # Decisions

  - `status` must be a string; otherwise throws with `typeOf status`.
  - `attrs` must be an attribute set; otherwise throws with `typeOf attrs`.
  - Each value is wrapped as `{ Value = value; Status = status; }` using `mapAttrs`.

  # Output

  >`AttrSet`
  : new attrset with same keys, each value wrapped in `{ Value, Status }`

  # Caveats

  - Validation happens before any transformation; invalid input fails early.
  - The original values are preserved exactly under `Value`.
  - Shallow only; nested attrsets are wrapped as whole values.

  # Dependencies

  - `attrsets.transformation` - mapAttrs
  - `types.predicates`        - isAttrs, isString, typeOf

  # Type
  ```nix
  lock :: string -> AttrSet -> AttrSet
  ```

  # Examples

  - `lock "locked" { homepage = "https://example.com"; searchEngine = "DuckDuckGo"; }`

  ```nix
  {
    homepage = { Value = "https://example.com"; Status = "locked"; };
    searchEngine = { Value = "DuckDuckGo"; Status = "locked"; };
  }
  ```

  - `lock "managed" { a = { b = 2; }; c = 3; }`

  ```nix
  {
    a = { Value = { b = 2; }; Status = "managed"; };
    c = { Value = 3; Status = "managed"; };
  }
  ```

  - `lock "locked" {}`

  ```nix
  {}
  ```
  */
  lock = status: attrs:
    if !isString status
    then throw "lockAttrs: status must be a string, got ${typeOf status}"
    else if !isAttrs attrs
    then throw "lockAttrs: attrs must be an attribute set, got ${typeOf attrs}"
    else
      mapAttrs (_key: value: {
        Value = value;
        Status = status;
      })
      attrs;

  /**
  Lock attributes with "locked" status.

  Equivalent to `lock "locked"`.

  # Input

  >`attrs`
  : attribute set to wrap; validated with `isAttrs`

  # Decisions

  - Delegates to `lock` with status `"locked"`.
  - Validation and wrapping behaviour identical to `lock`.

  # Output

  >`AttrSet`
  : new attrset with same keys, each value wrapped in `{ Value, Status = "locked" }`

  # Caveats

  - See `lock` for validation and wrapping rules.

  # Dependencies

  - `attrsets.generators` - lock

  # Type
  ```nix
  locked :: AttrSet -> AttrSet
  ```

  # Examples

  - `locked { enable = true; }`

  ```nix
  {
    enable = { Value = true; Status = "locked"; };
  }
  ```
  */
  locked = lock "locked";

  /**
  Lock attributes with "managed" status.

  Equivalent to `lock "managed"`.

  # Input

  >`attrs`
  : attribute set to wrap; validated with `isAttrs`

  # Decisions

  - Delegates to `lock` with status `"managed"`.
  - Validation and wrapping behaviour identical to `lock`.

  # Output

  >`AttrSet`
  : new attrset with same keys, each value wrapped in `{ Value, Status = "managed" }`

  # Caveats

  - See `lock` for validation and wrapping rules.

  # Dependencies

  - `attrsets.generators` - lock

  # Type
  ```nix
  managed :: AttrSet -> AttrSet
  ```

  # Examples

  - `managed { proxy = "http://proxy.example.com"; }`

  ```nix
  {
    proxy = { Value = "http://proxy.example.com"; Status = "managed"; };
  }
  ```
  */
  managed = lock "managed";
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
        lock = {
          basic = mkTest {
            desired = {
              x = {
                Value = 1;
                Status = "locked";
              };
            };
            outcome = lock "locked" {x = 1;};
          };

          nested = mkTest {
            desired = {
              a = {
                Value = {
                  b = 2;
                };
                Status = "managed";
              };
              c = {
                Value = 3;
                Status = "managed";
              };
            };
            outcome = lock "managed" {
              a = {
                b = 2;
              };
              c = 3;
            };
          };

          empty = mkTest {
            desired = {};
            outcome = lock "locked" {};
          };

          invalidStatus = mkThrows (lock 123 {x = 1;});
          invalidAttrs = mkThrows (lock "locked" "not-an-attrset");
        };

        locked = {
          basic = mkTest {
            desired = {
              enable = {
                Value = true;
                Status = "locked";
              };
            };
            outcome = locked {enable = true;};
          };
        };

        managed = {
          basic = mkTest {
            desired = {
              url = {
                Value = "https://example.com";
                Status = "managed";
              };
            };
            outcome = managed {url = "https://example.com";};
          };
        };
      };
  }

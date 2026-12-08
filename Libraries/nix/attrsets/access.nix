{
  __moduleRef,
  __,
  ...
}: let
  meta = let
    doc = ''
      # Access [Layer 1]

      Safe attribute access and selection utilities.

      Every function validates the shape of its input and throws a located
      error through `debug.module`, so call sites fail with the module and
      function that rejected the value instead of a raw builtin error.

      - `valueOr`: read a key with a fallback default
      - `nestedOr`: read a nested path with a fallback default
      - `pick`: keep only the listed keys
      - `omit`: remove the listed keys
      - `renameKey`: rename one key, preserving the rest
      - `mapKeys`: transform every key
      - `compact`: drop keys whose value is `null`

      # Dependencies

      - `attrsets.predicates`     - hasAttr
      - `attrsets.construction`   - listToAttrs
      - `attrsets.transformation` - filterAttrs, mapAttrsToList
      - `debug.module`            - mkModuleDebug, mkFn
      - `lists.aggregation`       - foldl'
      - `lists.predicates`        - elem
      - `types.predicates`        - isAttrs, isList
    '';
    functions = {
      inherit
        compact
        mapKeys
        nestedOr
        omit
        pick
        renameKey
        valueOr
        ;
    };
    exports = {
      local = functions;
      alias = {
        attrOr = valueOr;
        nestedOrAttrOr = nestedOr;
        attrPick = pick;
        attrOmit = omit;
        attrRename = renameKey;
        attrMapKeys = mapKeys;
        attrCompact = compact;
      };
    };
  in {inherit doc exports functions;};

  inherit (__.attrsets.predicates) hasAttr;
  inherit (__.attrsets.construction) listToAttrs;
  inherit (__.attrsets.transformation) filterAttrs mapAttrsToList;
  inherit (__.debug.module) mkFn mkModuleDebug;
  inherit (__.lists.aggregation) foldl';
  inherit (__.lists.predicates) elem;
  inherit (__.types.predicates) isAttrs isList;

  debug = mkModuleDebug __moduleRef;

  /**
  Get an attribute value with a fallback default.

  # Input

  >`attrs`
  : attrset to read from; validated with `isAttrs`

  >`key`
  : attribute name to look up; passed to `hasAttr` as-is

  >`default`
  : value returned when `key` is missing

  # Decisions

  - `attrs` is validated before the lookup, so a non-attrset fails with a
    located error rather than a builtin one.
  - Presence is checked with `hasAttr`, so a key that exists with a `null`
    value returns `null`, not `default`.
  - `default` is not forced when the key is present.

  # Output

  >`a`
  : the value at `key`, otherwise `default`

  # Caveats

  - Reads the top level only; use `nestedOr` for a path.
  - `key` is not type-checked here - a non-string reaches `hasAttr` and fails
    there.
  - `default` may hold any type; `valueOr` does not coerce it to match.

  # Dependencies

  - `attrsets.predicates` - hasAttr
  - `debug.module`        - mkModuleDebug, mkFn

  # Type
  ```nix
  valueOr :: Input -> a

  Input = {
    attrs   :: AttrSet;
    key     :: string;
    default :: a;
  }
  ```

  # Examples

  - `valueOr { attrs = { foo = "bar"; }; key = "foo"; default = "?"; }`

  ```nix
  "bar"
  ```

  - Present but null is preserved, not replaced

  ```nix
  valueOr { attrs = { foo = null; }; key = "foo"; default = "?"; }
  # => null
  ```

  - `valueOr { attrs = {}; key = "foo"; default = "?"; }`

  ```nix
  "?"
  ```
  */
  valueOr = {
    attrs,
    key,
    default,
  }:
    if !isAttrs attrs
    then
      throw (
        debug.withLoc {
          function = mkFn {
            name = "valueOr";
            fn = valueOr;
          };
          message = "attrs must be an attrset";
          input = attrs;
        }
      )
    else if hasAttr key attrs
    then attrs.${key}
    else default;

  /**
  Get a deeply nested attribute value, returning a default if any key
  along the path is missing.

  # Input

  >`attrs`
  : attrset to start from; validated with `isAttrs`

  >`path`
  : list of keys to descend through; validated with `isList`

  >`default`
  : value returned when the walk cannot continue

  # Decisions

  - `attrs` and `path` are validated in that order before traversal.
  - The path is walked with `foldl'`; a step continues only while the
    accumulator is an attrset that contains the key.
  - The first step that fails returns `default`, and the remaining keys are
    not visited.
  - An empty `path` returns `attrs` unchanged.

  # Output

  >`a`
  : the value at the end of `path`, otherwise `default`

  # Caveats

  - Intermediate values must be attrsets; a string, list, or number ends the
    walk and yields `default` rather than being indexed into.
  - `default` is returned for a missing key even if a later key would match.
  - Path elements are not type-checked here; a non-string fails in `hasAttr`.

  # Dependencies

  - `attrsets.predicates` - hasAttr
  - `debug.module`        - mkModuleDebug, mkFn
  - `lists.aggregation`   - foldl'
  - `types.predicates`    - isAttrs, isList

  # Type
  ```nix
  nestedOr :: Input -> a

  Input = {
    attrs   :: AttrSet;
    path    :: [string];
    default :: a;
  }
  ```

  # Examples

  - `nestedOr { attrs = { a.b.c = 1; }; path = ["a" "b" "c"]; default = 0; }`

  ```nix
  1
  ```

  - A missing middle key stops the walk

  ```nix
  nestedOr { attrs = { a.b = 1; }; path = ["a" "x" "c"]; default = 0; }
  # => 0
  ```

  - `nestedOr { attrs = {}; path = ["a"]; default = 0; }`

  ```nix
  0
  ```

  - An empty path returns the input unchanged

  ```nix
  nestedOr { attrs = { a = 1; }; path = []; default = 0; }
  # => { a = 1; }
  ```
  */
  nestedOr = {
    attrs,
    path,
    default,
  }:
    if !isAttrs attrs
    then
      throw (
        debug.withLoc {
          function = mkFn {
            name = "nestedOr";
            fn = nestedOr;
          };
          message = "attrs must be an attrset";
          input = attrs;
        }
      )
    else if !isList path
    then
      throw (
        debug.withLoc {
          function = mkFn {
            name = "nestedOr";
            fn = nestedOr;
          };
          message = "path must be a list of strings";
          input = path;
        }
      )
    else
      foldl' (acc: key:
        if isAttrs acc && hasAttr key acc
        then acc.${key}
        else default)
      attrs
      path;

  /**
  Return a new attrset containing only the listed keys.

  # Input

  >`attrs`
  : source attrset; validated with `isAttrs`

  >`keys`
  : keys to keep; validated with `isList`

  # Decisions

  - `attrs` and `keys` are validated in that order.
  - Membership is decided by `elem`, so duplicate entries in `keys` are
    harmless.
  - Keys listed but absent from `attrs` are dropped silently.

  # Output

  >`AttrSet`
  : the entries of `attrs` whose key appears in `keys`

  # Caveats

  - Shallow only; nested attrsets are copied whole, not filtered.
  - The order of `keys` does not survive, since the result is a normal
    attrset with sorted names.
  - No error is raised for a key that does not exist.

  # Dependencies

  - `attrsets.transformation` - filterAttrs
  - `debug.module`            - mkModuleDebug, mkFn
  - `lists.predicates`        - elem
  - `types.predicates`        - isAttrs, isList

  # Type
  ```nix
  pick :: Input -> AttrSet

  Input = {
    attrs :: AttrSet;
    keys  :: [string];
  }
  ```

  # Examples

  - `pick { attrs = { a = 1; b = 2; c = 3; }; keys = ["a" "c"]; }`

  ```nix
  {
    a = 1;
    c = 3;
  }
  ```

  - A missing key is ignored

  ```nix
  pick { attrs = { a = 1; }; keys = ["a" "z"]; }
  # => { a = 1; }
  ```
  */
  pick = {
    attrs,
    keys,
  }:
    if !isAttrs attrs
    then
      throw (
        debug.withLoc {
          function = mkFn {
            name = "pick";
            fn = pick;
          };
          message = "attrs must be an attrset";
          input = attrs;
        }
      )
    else if !isList keys
    then
      throw (
        debug.withLoc {
          function = mkFn {
            name = "pick";
            fn = pick;
          };
          message = "keys must be a list of strings";
          input = keys;
        }
      )
    else filterAttrs (key: _: elem key keys) attrs;

  /**
  Return a new attrset with the listed keys removed.

  # Input

  >`attrs`
  : source attrset; validated with `isAttrs`

  >`keys`
  : keys to remove; validated with `isList`

  # Decisions

  - `attrs` and `keys` are validated in that order.
  - Every key not listed is kept unchanged, values included.
  - Keys listed but absent from `attrs` are ignored silently.

  # Output

  >`AttrSet`
  : the entries of `attrs` whose key does not appear in `keys`

  # Caveats

  - Shallow only; nested attrsets are kept whole.
  - Removing all keys yields `{}`, never an error.
  - No error is raised for a key that does not exist.

  # Dependencies

  - `attrsets.transformation` - filterAttrs
  - `debug.module`            - mkModuleDebug, mkFn
  - `lists.predicates`        - elem
  - `types.predicates`        - isAttrs, isList

  # Type
  ```nix
  omit :: Input -> AttrSet

  Input = {
    attrs :: AttrSet;
    keys  :: [string];
  }
  ```

  # Examples

  - `omit { attrs = { a = 1; b = 2; c = 3; }; keys = ["b"]; }`

  ```nix
  {
    a = 1;
    c = 3;
  }
  ```

  - A missing key is ignored

  ```nix
  omit { attrs = { a = 1; }; keys = ["z"]; }
  # => { a = 1; }
  ```
  */
  omit = {
    attrs,
    keys,
  }:
    if !isAttrs attrs
    then
      throw (
        debug.withLoc {
          function = mkFn {
            name = "omit";
            fn = omit;
          };
          message = "attrs must be an attrset";
          input = attrs;
        }
      )
    else if !isList keys
    then
      throw (
        debug.withLoc {
          function = mkFn {
            name = "omit";
            fn = omit;
          };
          message = "keys must be a list of strings";
          input = keys;
        }
      )
    else filterAttrs (key: _: !(elem key keys)) attrs;

  /**
  Rename a single key in an attrset, preserving all other keys.

  A no-op if `from` does not exist.

  # Input

  >`attrs`
  : source attrset; validated with `isAttrs`

  >`from`
  : key to rename

  >`to`
  : new key name

  # Decisions

  - Only `attrs` is validated; `from` and `to` are used as keys as given.
  - An absent `from` returns `attrs` unchanged.
  - Otherwise `from` is dropped with `omit` and `to` is added holding the old
    value. See: _omit_

  # Output

  >`AttrSet`
  : `attrs` with `from` replaced by `to`

  # Caveats

  - A pre-existing `to` is overwritten; `renameKey` does not merge values.
  - `from` and `to` are not checked for equality; equal names rebuild the same
    attrset.
  - Shallow only; nested attrsets are moved whole.

  # Dependencies

  - `attrsets.access`     - omit
  - `attrsets.predicates` - hasAttr
  - `debug.module`        - mkModuleDebug, mkFn
  - `types.predicates`    - isAttrs

  # Type
  ```nix
  renameKey :: Input -> AttrSet

  Input = {
    attrs :: AttrSet;
    from  :: string;
    to    :: string;
  }
  ```

  # Examples

  - `renameKey { attrs = { foo = 1; bar = 2; }; from = "foo"; to = "baz"; }`

  ```nix
  {
    bar = 2;
    baz = 1;
  }
  ```

  - A missing `from` leaves the attrset untouched

  ```nix
  renameKey { attrs = { a = 1; }; from = "x"; to = "y"; }
  # => { a = 1; }
  ```

  - Renaming onto an existing key replaces its value

  ```nix
  renameKey { attrs = { a = 1; b = 2; }; from = "a"; to = "b"; }
  # => { b = 1; }
  ```
  */
  renameKey = {
    attrs,
    from,
    to,
  }:
    if !isAttrs attrs
    then
      throw (
        debug.withLoc {
          function = mkFn {
            name = "renameKey";
            fn = renameKey;
          };
          message = "attrs must be an attrset";
          input = attrs;
        }
      )
    else if !(hasAttr from attrs)
    then attrs
    else
      (omit {
        inherit attrs;
        keys = [from];
      })
      // {
        "${to}" = attrs.${from};
      };

  /**
  Transform all keys in an attrset using a function.

  Curried as `mapKeys fn attrs`, unlike the record-argument functions around
  it, since `fn` is the leading transformation.

  # Input

  >`fn`
  : unary key function; every key is replaced by `fn key`

  >`attrs`
  : attrset to rewrite; validated with `isAttrs`

  # Decisions

  - `attrs` is validated before any key is transformed; `fn` is trusted and
    called on every key.
  - Entries are rebuilt with `mapAttrsToList` and `listToAttrs`, so values are
    carried over untouched under their new names.
  - The resulting names are not checked for collisions.

  # Output

  >`AttrSet`
  : the same values, keyed by `fn key`

  # Caveats

  - Two keys that map to the same name collapse into one entry; `listToAttrs`
    keeps the first value and drops the rest silently.
  - The transformation is not reversible, even when `fn` is injective, unless
    the inverse is applied explicitly.
  - Shallow only; nested attrsets keep their own keys.

  # Dependencies

  - `attrsets.construction`   - listToAttrs
  - `attrsets.transformation` - mapAttrsToList
  - `debug.module`            - mkModuleDebug, mkFn
  - `types.predicates`        - isAttrs

  # Type
  ```nix
  mapKeys :: (string -> string) -> AttrSet -> AttrSet
  ```

  # Examples

  - `mapKeys (key: "prefix_" + key) { foo = 1; bar = 2; }`

  ```nix
  {
    prefix_bar = 2;
    prefix_foo = 1;
  }
  ```

  - Colliding names lose every value but the first

  ```nix
  mapKeys (_: "same") { a = 1; b = 2; }
  # => { same = 1; }
  ```
  */
  mapKeys = fn: attrs:
    if !isAttrs attrs
    then
      throw (
        debug.withLoc {
          function = mkFn {
            name = "mapKeys";
            fn = mapKeys;
          };
          message = "attrs must be an attrset";
          input = attrs;
        }
      )
    else
      listToAttrs (
        mapAttrsToList (key: val: {
          name = fn key;
          value = val;
        })
        attrs
      );

  /**
  Remove all keys whose value is null.

  # Input

  >`attrs`
  : source attrset; validated with `isAttrs`

  # Decisions

  - Only `null` values are dropped, by a direct `val != null` comparison.
  - Everything else is kept, including `0`, `false`, `""`, `[]`, and `{}`.

  # Output

  >`AttrSet`
  : `attrs` without its null-valued entries

  # Caveats

  - This is a null filter, not an emptiness filter; pair it with
    `content.emptiness` when empty values should also disappear.
  - Shallow only; nulls inside nested attrsets survive.
  - The values that remain are the originals, not copies.

  # Dependencies

  - `attrsets.transformation` - filterAttrs
  - `debug.module`            - mkModuleDebug, mkFn
  - `types.predicates`        - isAttrs

  # Type
  ```nix
  compact :: AttrSet -> AttrSet
  ```

  # Examples

  - `compact { a = 1; b = null; c = "x"; }`

  ```nix
  {
    a = 1;
    c = "x";
  }
  ```

  - Falsy and empty values are kept

  ```nix
  compact { a = 0; b = false; c = ""; d = []; }
  # => { a = 0; b = false; c = ""; d = []; }
  ```
  */
  compact = attrs:
    if !isAttrs attrs
    then
      throw (
        debug.withLoc {
          function = mkFn {
            name = "compact";
            fn = compact;
          };
          message = "attrs must be an attrset";
          input = attrs;
        }
      )
    else filterAttrs (_: val: val != null) attrs;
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
        valueOr = {
          existingKey = mkTest {
            desired = "bar";
            command = ''valueOr { attrs = { foo = "bar"; }; key = "foo"; default = "?"; }'';
            outcome = valueOr {
              attrs = {
                foo = "bar";
              };
              key = "foo";
              default = "?";
            };
          };
          missingKey = mkTest {
            desired = "?";
            command = ''valueOr { attrs = {}; key = "foo"; default = "?"; }'';
            outcome = valueOr {
              attrs = {};
              key = "foo";
              default = "?";
            };
          };
          nullValuePreserved = mkTest {
            desired = null;
            command = ''valueOr { attrs = { foo = null; }; key = "foo"; default = "?"; }'';
            outcome = valueOr {
              attrs = {
                foo = null;
              };
              key = "foo";
              default = "?";
            };
          };
        };

        nestedOr = {
          deepPath = mkTest {
            desired = 1;
            command = ''nestedOr { attrs = { a.b.c = 1; }; path = ["a" "b" "c"]; default = 0; }'';
            outcome = nestedOr {
              attrs = {
                a.b.c = 1;
              };
              path = [
                "a"
                "b"
                "c"
              ];
              default = 0;
            };
          };
          missingMiddle = mkTest {
            desired = 0;
            command = ''nestedOr { attrs = { a.b = 1; }; path = ["a" "x" "c"]; default = 0; }'';
            outcome = nestedOr {
              attrs = {
                a.b = 1;
              };
              path = [
                "a"
                "x"
                "c"
              ];
              default = 0;
            };
          };
          emptyAttrs = mkTest {
            desired = 0;
            command = ''nestedOr { attrs = {}; path = ["a"]; default = 0; }'';
            outcome = nestedOr {
              attrs = {};
              path = ["a"];
              default = 0;
            };
          };
        };

        pick = {
          selectsKeys = mkTest {
            desired = {
              a = 1;
              c = 3;
            };
            command = ''pick { attrs = { a = 1; b = 2; c = 3; }; keys = ["a" "c"]; }'';
            outcome = pick {
              attrs = {
                a = 1;
                b = 2;
                c = 3;
              };
              keys = [
                "a"
                "c"
              ];
            };
          };
          missingKeysIgnored = mkTest {
            desired = {
              a = 1;
            };
            command = ''pick { attrs = { a = 1; }; keys = ["a" "z"]; }'';
            outcome = pick {
              attrs = {
                a = 1;
              };
              keys = [
                "a"
                "z"
              ];
            };
          };
        };

        omit = {
          removesKeys = mkTest {
            desired = {
              a = 1;
              c = 3;
            };
            command = ''omit { attrs = { a = 1; b = 2; c = 3; }; keys = ["b"]; }'';
            outcome = omit {
              attrs = {
                a = 1;
                b = 2;
                c = 3;
              };
              keys = ["b"];
            };
          };
          missingKeysIgnored = mkTest {
            desired = {
              a = 1;
            };
            command = ''omit { attrs = { a = 1; }; keys = ["z"]; }'';
            outcome = omit {
              attrs = {
                a = 1;
              };
              keys = ["z"];
            };
          };
        };

        renameKey = {
          renamesExisting = mkTest {
            desired = {
              baz = 1;
              bar = 2;
            };
            command = ''renameKey { attrs = { foo = 1; bar = 2; }; from = "foo"; to = "baz"; }'';
            outcome = renameKey {
              attrs = {
                foo = 1;
                bar = 2;
              };
              from = "foo";
              to = "baz";
            };
          };
          noopIfMissing = mkTest {
            desired = {
              a = 1;
            };
            command = ''renameKey { attrs = { a = 1; }; from = "x"; to = "y"; }'';
            outcome = renameKey {
              attrs = {
                a = 1;
              };
              from = "x";
              to = "y";
            };
          };
        };

        mapKeys = {
          prefixesKeys = mkTest {
            desired = {
              prefix_foo = 1;
              prefix_bar = 2;
            };
            command = ''mapKeys (key: "prefix_" + key) { foo = 1; bar = 2; }'';
            outcome = mapKeys (key: "prefix_" + key) {
              foo = 1;
              bar = 2;
            };
          };
        };

        compact = {
          removesNulls = mkTest {
            desired = {
              a = 1;
              c = "x";
            };
            command = ''compact { a = 1; b = null; c = "x"; }'';
            outcome = compact {
              a = 1;
              b = null;
              c = "x";
            };
          };
          keepsZeroAndFalse = mkTest {
            desired = {
              a = 0;
              b = false;
            };
            command = "compact { a = 0; b = false; }";
            outcome = compact {
              a = 0;
              b = false;
            };
          };
        };
      };
  }

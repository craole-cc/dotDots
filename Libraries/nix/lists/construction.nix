{
  __moduleRef,
  __,
  ...
}: let
  meta = let
    doc = ''
      # Construction [Layer 1]

      Constructors for normalized lists, membership validators, and enums.

      - `asList`: normalize a value, a list, or an options attrset into a list,
        optionally dropping `null` and `false` entries.
      - `mkCheckList`: build a membership predicate from a value or list.
      - `mkValidator`: build a `{ check, list }` validator around an allowed list.
      - `mkCaseInsensitiveValidator`: `mkValidator` with `exact = false`.
      - `mkCaseSensitiveValidator`: `mkValidator` with `exact = true`.
      - `mkDenyValidator`: build a validator that rejects listed values.
      - `mkPredicateValidator`: build a validator from a predicate function.
      - `mkEnum`: build an enum with values, aliases, a validator, and `resolve`.

      # Dependencies

      - `attrsets.access`        - attrNames
      - `attrsets.predicates`    - hasAttr
      - `debug.module`           - mkModuleDebug
      - `lists.construction`     - toList
      - `lists.predicates`       - elem, isIn, isInExact
      - `lists.transformation`   - filter
      - `strings.access`         - stringLength
      - `strings.predicates`     - hasPrefix
      - `strings.transformation` - toLower
      - `types.predicates`       - isAttrs, isFunction, isList
    '';
    functions = {
      inherit
        asList
        mkCaseInsensitiveValidator
        mkCaseSensitiveValidator
        mkCheckList
        mkDenyValidator
        mkEnum
        mkPredicateValidator
        mkValidator
        ;
    };
    exports = {
      local = functions;
      alias = {
        inherit
          (functions)
          asList
          mkCaseInsensitiveValidator
          mkCaseSensitiveValidator
          mkCheckList
          mkDenyValidator
          mkEnum
          mkPredicateValidator
          mkValidator
          ;
      };
    };
  in {inherit doc exports functions;};

  inherit (__.attrsets.access) attrNames;
  inherit (__.attrsets.predicates) hasAttr;
  inherit (__.lists.construction) toList;
  inherit (__.lists.predicates) elem isIn isInExact;
  inherit (__.lists.transformation) filter;
  inherit (__.strings.access) stringLength;
  inherit (__.strings.predicates) hasPrefix;
  inherit (__.strings.transformation) toLower;
  inherit (__.types.predicates) isAttrs isFunction isList;

  debug = __.debug.module.mkModuleDebug __moduleRef;

  /**
  Normalize a value, a list, or an options attrset into a list.

  A non-attrset argument is taken as the value to normalize. An attrset carries
  the value in `value`, plus `filterNulls` and `filterFalse`, both defaulting to
  `true`.

  # Input

  >`a | [a] | null`
  : the value to normalize

  >`{ value :: a | [a] | null ?; filterNulls :: bool ?; filterFalse :: bool ?; }`
  : the value in `value`, plus options; both options default to `true`

  # Decisions

  - An attrset argument is read as options; anything else is the value.
  - The value is normalized with `toList`, which wraps rather than flattens and
    turns `null` into `[ null ]`.
  - Entries equal to `null` are dropped unless `filterNulls = false`; entries
    equal to `false` are dropped unless `filterFalse = false`.
  - Empty strings are values, not empties, and are preserved.

  # Output

  >`[a]`
  : the normalized list

  # Caveats

  - A misspelled option key is ignored and silently falls back to the default.
  - `filterFalse` only removes `false`; it leaves `null` alone.
  - Nested lists stay single entries; nothing is flattened.

  # Dependencies

  - `lists.construction`   - toList
  - `lists.transformation` - filter
  - `types.predicates`     - isAttrs, isList

  # Type
  ```nix
  asList :: a | [a] | null | {
    value :: a | [a] | null,   # optional, default null
    filterNulls :: bool,       # optional, default true
    filterFalse :: bool,       # optional, default true
  } -> [a]
  ```

  # Examples

  - `asList "foo"`

  ```nix
  ["foo"]
  ```

  - `asList ["foo" null "bar" false]`

  ```nix
  ["foo" "bar"]
  ```

  - `asList null`

  ```nix
  []
  ```

  - `asList ""`

  ```nix
  [""]
  ```

  - `asList { value = ["foo" null false "bar"]; }`

  ```nix
  ["foo" "bar"]
  ```

  - `asList { value = ["foo" null false "bar"]; filterNulls = false; }`

  ```nix
  ["foo" null "bar"]
  ```

  - `asList { value = ["foo" null false "bar"]; filterNulls = false; filterFalse = false; }`

  ```nix
  ["foo" null false "bar"]
  ```
  */
  asList = args: let
    isOpts = isAttrs args && !(isList args);
    value =
      if isOpts
      then args.value or null
      else args;

    doFilterNulls =
      if isOpts
      then args.filterNulls or true
      else true;
    doFilterFalse =
      if isOpts
      then args.filterFalse or true
      else true;
    base = toList value;
    afterNulls =
      if doFilterNulls
      then filter (val: val != null) base
      else base;
    result =
      if doFilterFalse
      then filter (val: val != false) afterNulls
      else afterNulls;
  in
    result;

  /**
  Build a membership predicate over a normalized list.

  The check list goes through `asList`, so a single value and a list behave the
  same. Unless `exact = true`, both the check list and each tested value are
  lowercased before comparison.

  # Input

  >`{ check :: a | [a]; exact :: bool ?; }`
  : values to accept; `exact` defaults to `false`

  # Decisions

  - `check` is normalized with `asList`, which also drops `null` entries.
  - With `exact = false` every check entry is lowercased with `toLower`, and each
    tested value is lowercased before comparison.
  - `null` is compared against the normalized list directly, without
    lowercasing.

  # Output

  >`a -> bool`
  : the membership predicate

  # Caveats

  - Intended for strings: with `exact = false` a non-string tested value reaches
    `toLower` and throws. Use `exact = true` for non-string values.
  - `null` cannot match, because `asList` drops it from `check`.
  - The guard for a non-list `check` is unreachable, since `asList` always
    returns a list.

  # Dependencies

  - `lists.construction`     - asList
  - `lists.predicates`       - elem
  - `strings.transformation` - toLower

  # Type
  ```nix
  mkCheckList :: { check :: a | [a], exact :: bool } -> (a -> bool)
  ```

  # Examples

  - `(mkCheckList { check = ["foo" "bar"]; }) "FOO"`

  ```nix
  true
  ```

  - `(mkCheckList { check = ["foo" "bar"]; }) "baz"`

  ```nix
  false
  ```

  - `(mkCheckList { check = ["foo" "bar"]; exact = true; }) "FOO"`

  ```nix
  false
  ```

  - `(mkCheckList { check = [1 2]; exact = true; }) 1`

  ```nix
  true
  ```
  */
  mkCheckList = {
    check,
    exact ? false,
  }: let
    checkList = asList check;
    normalizedList =
      if exact
      then checkList
      else map toLower checkList;
  in
    if !isList checkList
    then
      throw (
        debug.withDoc {
          function = "mkCheckList";
          message = "check must be a value or list of values";
          signature = "{ check :: a | [a], exact :: Bool } -> (a -> Bool)";
          input = check;
          example = debug.mkExample {
            cmd = ''mkCheckList { check = ["foo" "bar"]; }'';
            res = "(a -> Bool)";
          };
        }
      )
    else if exact
    then (e: elem e normalizedList)
    else
      (e:
        if e == null
        then elem null normalizedList
        else elem (toLower e) normalizedList);

  /**
  Build a validator around an allowed-value list.

  The result pairs the membership `check` from `mkCheckList` with the list it
  was built from.

  # Input

  >`{ list :: [a]; exact :: bool ?; }`
  : allowed values; `exact` defaults to `false`

  # Decisions

  - `list` must already be a list; anything else throws a documented error
    instead of being wrapped.
  - `check` delegates to `mkCheckList` with the same `exact` setting.

  # Output

  >`{ check :: a -> bool; list :: [a]; }`
  : the validator and the allowed list

  # Caveats

  - Unlike `mkCheckList`, a single value is not accepted: `list` is validated.
  - The case-insensitivity and string-only behaviour of `mkCheckList` carry
    over.

  # Dependencies

  - `lists.construction` - mkCheckList
  - `types.predicates`   - isList

  # Type
  ```nix
  mkValidator :: { list :: [a], exact :: bool } -> { check :: a -> bool, list :: [a] }
  ```

  # Examples

  - `(mkValidator { list = ["foo" "bar"]; }).check "FOO"`

  ```nix
  true
  ```

  - `(mkValidator { list = ["foo" "bar"]; exact = true; }).check "FOO"`

  ```nix
  false
  ```

  - `(mkValidator { list = ["foo" "bar"]; }).list`

  ```nix
  ["foo" "bar"]
  ```
  */
  mkValidator = {
    list,
    exact ? false,
  }:
    if !isList list
    then
      throw (
        debug.withDoc {
          function = "mkValidator";
          message = "list must be a list of values";
          signature = "{ list :: [a], exact :: Bool? } -> { check :: a -> Bool, list :: [a] }";
          input = list;
          example = debug.mkExample {
            cmd = ''mkValidator { list = ["foo" "bar"]; }'';
            res = "{ check = ...; list = [\"foo\" \"bar\"]; }";
          };
        }
      )
    else {
      check = mkCheckList {
        check = list;
        inherit exact;
      };
      inherit list;
    };

  /**
  Build a case-insensitive validator.

  Convenience wrapper for `mkValidator` with `exact = false`.

  # Input

  >`[a]`
  : allowed values

  # Output

  >`{ check :: a -> bool; list :: [a]; }`
  : the validator and the allowed list

  # Dependencies

  - `lists.construction` - mkValidator

  # Type
  ```nix
  mkCaseInsensitiveValidator :: [a] -> { check :: a -> bool, list :: [a] }
  ```

  # Examples

  - `(mkCaseInsensitiveValidator ["foo" "bar"]).check "FOO"`

  ```nix
  true
  ```

  - `(mkCaseInsensitiveValidator ["foo" "bar"]).check "baz"`

  ```nix
  false
  ```
  */
  mkCaseInsensitiveValidator = list:
    mkValidator {
      inherit list;
      exact = false;
    };

  /**
  Build a case-sensitive validator.

  Convenience wrapper for `mkValidator` with `exact = true`.

  # Input

  >`[a]`
  : allowed values

  # Output

  >`{ check :: a -> bool; list :: [a]; }`
  : the validator and the allowed list

  # Dependencies

  - `lists.construction` - mkValidator

  # Type
  ```nix
  mkCaseSensitiveValidator :: [a] -> { check :: a -> bool, list :: [a] }
  ```

  # Examples

  - `(mkCaseSensitiveValidator ["foo" "bar"]).check "foo"`

  ```nix
  true
  ```

  - `(mkCaseSensitiveValidator ["foo" "bar"]).check "FOO"`

  ```nix
  false
  ```
  */
  mkCaseSensitiveValidator = list:
    mkValidator {
      inherit list;
      exact = true;
    };

  /**
  Build a validator that rejects the listed values.

  # Input

  >`{ list :: [a]; exact :: bool ?; }`
  : values to reject; `exact` defaults to `false`

  # Decisions

  - `list` must already be a list; anything else throws a documented error.
  - With `exact = false` the membership test is `isIn`, which is
    case-insensitive; with `exact = true` it is `isInExact`.

  # Output

  >`{ check :: a -> bool; list :: [a]; }`
  : the validator and the rejected list

  # Caveats

  - Only the listed values are rejected; everything else passes, including
    `null`.

  # Dependencies

  - `lists.predicates` - isIn, isInExact
  - `types.predicates` - isList

  # Type
  ```nix
  mkDenyValidator :: { list :: [a], exact :: bool } -> { check :: a -> bool, list :: [a] }
  ```

  # Examples

  - `(mkDenyValidator { list = ["admin" "root"]; }).check "user"`

  ```nix
  true
  ```

  - `(mkDenyValidator { list = ["admin" "root"]; }).check "ADMIN"`

  ```nix
  false
  ```

  - `(mkDenyValidator { list = ["admin" "root"]; exact = true; }).check "ADMIN"`

  ```nix
  true
  ```
  */
  mkDenyValidator = {
    list,
    exact ? false,
  }:
    if !isList list
    then
      throw (
        debug.withDoc {
          function = "mkDenyValidator";
          message = "list must be a list of values";
          signature = "{ list :: [a], exact :: Bool? } -> { check :: a -> Bool, list :: [a] }";
          input = list;
          example = debug.mkExample {
            cmd = ''mkDenyValidator { list = ["admin" "root"]; }'';
            res = "{ check = ...; list = [\"admin\" \"root\"]; }";
          };
        }
      )
    else {
      check = name:
        if exact
        then !(isInExact name list)
        else !(isIn name list);
      inherit list;
    };

  /**
  Wrap a predicate function as a validator.

  # Input

  >`a -> bool`
  : the predicate to adopt as `check`

  # Decisions

  - A non-function argument throws a documented error.

  # Output

  >`{ check :: a -> bool; predicate :: a -> bool; }`
  : the validator and the predicate it wraps

  # Dependencies

  - `types.predicates` - isFunction

  # Type
  ```nix
  mkPredicateValidator :: (a -> bool) -> { check :: a -> bool, predicate :: a -> bool }
  ```

  # Examples

  - `(mkPredicateValidator (hasPrefix "user_")).check "user_alice"`

  ```nix
  true
  ```

  - `(mkPredicateValidator (hasPrefix "user_")).check "admin_bob"`

  ```nix
  false
  ```
  */
  mkPredicateValidator = predicate:
    if !isFunction predicate
    then
      throw (
        debug.withDoc {
          function = "mkPredicateValidator";
          message = "predicate must be a function";
          signature = "(a -> Bool) -> { check :: a -> Bool, predicate :: (a -> Bool) }";
          input = predicate;
          example = debug.mkExample {
            cmd = ''mkPredicateValidator (hasPrefix "user_")'';
            res = "{ check = ...; predicate = ...; }";
          };
        }
      )
    else {
      check = predicate;
      inherit predicate;
    };

  /**
  Build an enum from a list, or from values plus aliases.

  # Input

  >`[a]`
  : the values

  >`{ values :: [a] | AttrSet ?; aliases :: AttrSet ?; nullable :: bool ?; }`
  : values, aliases, and whether `null` passes the validator; `nullable` defaults
  to `false`

  # Decisions

  - A list input becomes `values`.
  - An attrset without `values` uses its own attribute names as `values`.
  - A `values` attrset is reduced to its attribute names.
  - `allValues` is `values ++ attrNames aliases`, so aliases pass the validator
    without being values themselves.
  - `validator.check` accepts `null` only when `nullable = true`; otherwise it
    delegates to `mkCaseInsensitiveValidator allValues`.
  - `resolve` replaces an alias with its target once, and returns anything else
    unchanged.

  # Output

  >`{ values :: [a]; aliases :: AttrSet; nullable :: bool; allValues :: [a]; validator :: { check :: a -> bool, list :: [a] }; resolve :: a -> a; }`
  : the enum

  # Caveats

  - `resolve` is a single step: an alias pointing at another alias returns the
    intermediate name.
  - `resolve null` returns `null` whatever `nullable` says; `nullable` only
    affects `validator.check`.
  - Unknown values pass `resolve` through unchanged, since it is not a
    validator.

  # Dependencies

  - `attrsets.access`     - attrNames
  - `attrsets.predicates` - hasAttr
  - `lists.construction`  - mkCaseInsensitiveValidator
  - `types.predicates`    - isAttrs, isList

  # Type
  ```nix
  mkEnum :: [a] | {
    values :: [a] | AttrSet,   # optional
    aliases :: AttrSet,        # optional, default {}
    nullable :: bool,          # optional, default false
  } -> Enum

  Enum = {
    values :: [a],
    aliases :: AttrSet,
    nullable :: bool,
    allValues :: [a],
    validator :: { check :: a -> bool, list :: [a] },
    resolve :: a -> a,
  }
  ```

  # Examples

  - `(mkEnum ["red" "green" "blue"]).validator.check "RED"`

  ```nix
  true
  ```

  - `(mkEnum { values = ["administrator"]; aliases = { admin = "administrator"; }; }).validator.check "admin"`

  ```nix
  true
  ```

  - `(mkEnum { values = ["administrator"]; aliases = { admin = "administrator"; }; }).allValues`

  ```nix
  ["administrator" "admin"]
  ```

  - `(mkEnum { values = ["administrator"]; aliases = { admin = "administrator"; }; }).resolve "admin"`

  ```nix
  "administrator"
  ```

  - `(mkEnum { values = ["a"]; nullable = true; }).validator.check null`

  ```nix
  true
  ```
  */
  mkEnum = input:
    if !(isList input || isAttrs input)
    then
      throw (
        debug.withDoc {
          function = "mkEnum";
          message = "input must be a list of values or an attrset with values and aliases";
          signature = "[a] | { values :: [a], aliases :: AttrSet } -> Enum";
          inherit input;
          example = debug.mkExample {
            cmd = ''mkEnum { values = ["admin" "user"]; aliases = { root = "admin"; }; }'';
            res = "{ values = [...]; aliases = {...}; allValues = [...]; validator = ...; resolve = ...; }";
          };
        }
      )
    else let
      normalized =
        if isList input
        then {values = input;}
        else if input ? values
        then
          input
          // {
            values =
              if isList input.values
              then input.values
              else attrNames input.values;
          }
        else {values = attrNames input;};

      inherit (normalized) values;
      aliases = normalized.aliases or {};
      nullable = normalized.nullable or false;
      allValues = values ++ (attrNames aliases);
    in {
      inherit
        values
        aliases
        nullable
        allValues
        ;
      validator = {
        check = val:
          if val == null
          then nullable
          else (mkCaseInsensitiveValidator allValues).check val;
        list = allValues;
      };
      resolve = value:
        if value == null
        then null
        else if hasAttr value aliases
        then aliases.${value}
        else value;
    };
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
        mkCheckList = {
          caseInsensitiveByDefault = mkTest {
            desired = true;
            command = ''(mkCheckList { check = ["foo" "bar"]; }) "FOO"'';
            outcome =
              (mkCheckList {
                check = [
                  "foo"
                  "bar"
                ];
              })
              "FOO";
          };
          caseSensitiveWithExact = mkTest {
            desired = false;
            command = ''(mkCheckList { check = ["foo" "bar"]; exact = true; }) "FOO"'';
            outcome =
              (mkCheckList {
                check = [
                  "foo"
                  "bar"
                ];
                exact = true;
              })
              "FOO";
          };
          matchesExactValue = mkTest {
            desired = true;
            command = ''(mkCheckList { check = ["foo" "bar"]; }) "foo"'';
            outcome =
              (mkCheckList {
                check = [
                  "foo"
                  "bar"
                ];
              })
              "foo";
          };
          rejectsAbsentValue = mkTest {
            desired = false;
            command = ''(mkCheckList { check = ["foo" "bar"]; }) "baz"'';
            outcome =
              (mkCheckList {
                check = [
                  "foo"
                  "bar"
                ];
              })
              "baz";
          };
          rejectsNull = mkTest {
            desired = false;
            command = ''(mkCheckList { check = ["foo"]; }) null'';
            outcome = (mkCheckList {check = ["foo"];}) null;
          };
          singleStringCheck = mkTest {
            desired = true;
            command = ''(mkCheckList { check = "foo"; }) "FOO"'';
            outcome = (mkCheckList {check = "foo";}) "FOO";
          };
        };

        mkValidator = {
          caseInsensitiveByDefault = mkTest {
            desired = true;
            command = ''(mkValidator { list = ["foo" "bar"]; }).check "FOO"'';
            outcome =
              (mkValidator {
                list = [
                  "foo"
                  "bar"
                ];
              }).check
              "FOO";
          };
          caseSensitiveWithExact = mkTest {
            desired = false;
            command = ''(mkValidator { list = ["foo" "bar"]; exact = true; }).check "FOO"'';
            outcome =
              (mkValidator {
                list = [
                  "foo"
                  "bar"
                ];
                exact = true;
              }).check
              "FOO";
          };
          allowsValueInList = mkTest {
            desired = true;
            command = ''(mkValidator { list = ["foo" "bar"]; }).check "foo"'';
            outcome =
              (mkValidator {
                list = [
                  "foo"
                  "bar"
                ];
              }).check
              "foo";
          };
          deniesValueNotInList = mkTest {
            desired = false;
            command = ''(mkValidator { list = ["foo" "bar"]; }).check "baz"'';
            outcome =
              (mkValidator {
                list = [
                  "foo"
                  "bar"
                ];
              }).check
              "baz";
          };
          exportsListAttribute = mkTest {
            desired = [
              "foo"
              "bar"
            ];
            command = ''(mkValidator { list = ["foo" "bar"]; }).list'';
            outcome =
              (mkValidator {
                list = [
                  "foo"
                  "bar"
                ];
              }).list;
          };
        };

        mkCaseInsensitiveValidator = {
          allowsCaseVariations = mkTest {
            desired = true;
            command = ''(mkCaseInsensitiveValidator ["foo" "bar"]).check "FOO"'';
            outcome =
              (mkCaseInsensitiveValidator [
                "foo"
                "bar"
              ]).check
              "FOO";
          };
          deniesValueNotInList = mkTest {
            desired = false;
            command = ''(mkCaseInsensitiveValidator ["foo" "bar"]).check "baz"'';
            outcome =
              (mkCaseInsensitiveValidator [
                "foo"
                "bar"
              ]).check
              "baz";
          };
        };

        mkCaseSensitiveValidator = {
          deniesWrongCase = mkTest {
            desired = false;
            command = ''(mkCaseSensitiveValidator ["foo" "bar"]).check "FOO"'';
            outcome =
              (mkCaseSensitiveValidator [
                "foo"
                "bar"
              ]).check
              "FOO";
          };
          allowsExactMatch = mkTest {
            desired = true;
            command = ''(mkCaseSensitiveValidator ["foo" "bar"]).check "foo"'';
            outcome =
              (mkCaseSensitiveValidator [
                "foo"
                "bar"
              ]).check
              "foo";
          };
        };

        mkDenyValidator = {
          allowsValueNotInDenylist = mkTest {
            desired = true;
            command = ''(mkDenyValidator { list = ["admin" "root"]; }).check "user"'';
            outcome =
              (mkDenyValidator {
                list = [
                  "admin"
                  "root"
                ];
              }).check
              "user";
          };
          deniesValueInDenylist = mkTest {
            desired = false;
            command = ''(mkDenyValidator { list = ["admin" "root"]; }).check "admin"'';
            outcome =
              (mkDenyValidator {
                list = [
                  "admin"
                  "root"
                ];
              }).check
              "admin";
          };
          caseInsensitiveByDefault = mkTest {
            desired = false;
            command = ''(mkDenyValidator { list = ["admin" "root"]; }).check "ADMIN"'';
            outcome = (mkDenyValidator {list = ["admin" "root"];}).check "ADMIN";
          };
          caseSensitiveWithExact = mkTest {
            desired = true;
            command = ''(mkDenyValidator { list = ["admin" "root"]; exact = true; }).check "ADMIN"'';
            outcome = (mkDenyValidator {
              list = ["admin" "root"];
              exact = true;
            }).check "ADMIN";
          };
        };

        mkPredicateValidator = {
          usesCustomPredicate = mkTest {
            desired = true;
            command = ''(mkPredicateValidator (hasPrefix "user_")).check "user_alice"'';
            outcome = (mkPredicateValidator (hasPrefix "user_")).check "user_alice";
          };
          failsWhenPredicateFails = mkTest {
            desired = false;
            command = ''(mkPredicateValidator (hasPrefix "user_")).check "admin_bob"'';
            outcome = (mkPredicateValidator (hasPrefix "user_")).check "admin_bob";
          };
          worksWithLengthCheck = mkTest {
            desired = true;
            command = ''(mkPredicateValidator (s: stringLength s >= 3)).check "abc"'';
            outcome = (mkPredicateValidator (s: stringLength s >= 3)).check "abc";
          };
        };

        mkEnum = {
          simpleEnumCheck = mkTest {
            desired = true;
            command = ''(mkEnum ["red" "green" "blue"]).validator.check "RED"'';
            outcome =
              (mkEnum [
                "red"
                "green"
                "blue"
              ]).validator.check
              "RED";
          };
          aliasCheck = mkTest {
            desired = true;
            command = ''(mkEnum { values = ["administrator"]; aliases = { admin = "administrator"; }; }).validator.check "admin"'';
            outcome =
              (mkEnum {
                values = ["administrator"];
                aliases = {
                  admin = "administrator";
                };
              }).validator.check
              "admin";
          };
          resolveAlias = mkTest {
            desired = "administrator";
            command = ''(mkEnum { values = ["administrator"]; aliases = { admin = "administrator"; }; }).resolve "admin"'';
            outcome =
              (mkEnum {
                values = ["administrator"];
                aliases = {
                  admin = "administrator";
                };
              }).resolve
              "admin";
          };
          resolveCanonical = mkTest {
            desired = "administrator";
            command = ''(mkEnum { values = ["administrator"]; aliases = { admin = "administrator"; }; }).resolve "administrator"'';
            outcome =
              (mkEnum {
                values = ["administrator"];
                aliases = {
                  admin = "administrator";
                };
              }).resolve
              "administrator";
          };
        };
      };
  }

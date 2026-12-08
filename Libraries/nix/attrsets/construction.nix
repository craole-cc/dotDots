{__, ...}: let
  meta = let
    doc = ''
      # Construction [Layer 1]

      Optional attribute construction helpers, conditional attribute sets
      and keyword-based attrset building.

      - `optionalAttr`: construct a named attribute when predicate is true and
        value is not null
      - `optionalAttrs`: pass through remaining attrs when condition is true

      # Dependencies

      - `attrsets.predicates`     - isAttrs
      - `attrsets.construction`   - optionalAttrs
      - `lists.access`            - elemAt, length
      - `types.predicates`        - isBool, isList
    '';
    functions = {inherit optionalAttr asAttrs;};
    exports = {
      local = functions;
      alias = {};
    };
  in {inherit doc exports functions;};

  inherit (__.attrsets.predicates) isAttrs;
  inherit (__.attrsets.construction) optionalAttrs;
  inherit (__.lists.access) elemAt length;
  inherit (__.types.predicates) isBool isList;

  /**
  Construct a single named attribute when the predicate is true and the value
  is not null; otherwise return `{}`. Arguments are curried as
  `optionalAttr predicate name value`.

  Boolean predicates are used directly. For other predicates, null and `{}`
  are false; all other values, including `[]`, `""` and `0`, are true.
  Empty lists and strings are also retained as values. To omit an empty list,
  use an explicit predicate such as `after != []`.

  # Input

  >`predicate`
  : any value; booleans used directly, others coerce to bool (null and `{}` are false)

  >`name`
  : attribute name to construct

  >`value`
  : attribute value; null is treated as "not present"

  # Decisions

  - Boolean predicates are used directly without coercion
  - Non-boolean predicates: null and `{}` evaluate to false; all other values
    (including `[]`, `""`, `0`) evaluate to true
  - Value is checked for null: if null, return `{}` regardless of predicate
  - Uses `optionalAttrs` internally for the conditional construction

  # Output

  >`AttrSet`
  : `{"${name}" = value;}` when condition holds and value is not null, otherwise `{}`

  # Caveats

  - Empty lists and strings are truthy and their values are retained
  - To exclude empty lists, use an explicit predicate like `after != []`

  # Dependencies

  - `attrsets.predicates` - isAttrs
  - `attrsets.construction` - optionalAttrs
  - `lists.access` - elemAt, length
  - `types.predicates` - isBool, isList

  # Type
  ```nix
  optionalAttr :: Any -> String -> a -> AttrSet

  Input = {
    predicate :: Any;
    name      :: String;
    value     :: a;
  }
  ```

  # Examples

  - `optionalAttr true "port" 8080`

  ```nix
  { port = 8080; }
  ```

  - `optionalAttr false "port" 8080`

  ```nix
  {}
  ```

  - `optionalAttr true "port" null`

  ```nix
  {}
  ```

  - `optionalAttr {} "enabled" true`

  ```nix
  {}
  ```

  - `optionalAttr [] "after" []`

  ```nix
  { after = []; }
  ```

  - `optionalAttr ([] != []) "after" []`

  ```nix
  {}
  ```
  */
  optionalAttr = predicate: name: value: let
    #? Auto-coerce non-booleans: non-null and non-empty attrsets evaluate to true
    condition =
      if isBool predicate
      then predicate
      else predicate != null && (!isAttrs predicate || predicate != {});
  in
    optionalAttrs (condition && value != null) {
      "${name}" = value;
    };

  /**
  Construct an optional attribute set from a single argument.

  A plain attribute set passes through unchanged. Use `__condition`, `__name`
  and `__value` to control inclusion, wrap a value under a name, or supply an
  explicit value. These reserved keys are removed from the returned attributes.
  The condition defaults to true; null and an empty attribute set are false,
  while other non-Boolean conditions are true.

  With `__name`, the value defaults to the remaining attributes, or true when
  none remain. A null named value is omitted. Without `__name`, the remaining
  attributes are returned only when the resolved value is a non-empty attribute
  set; `__value` controls that check but does not replace those attributes.

  Positional lists use `[ condition name value ]`, with the value defaulting to
  true.

  # Input

  >`Input`
  : can be an AttrSet with optional reserved keys, or a positional list

  Input = {
    condition :: Bool (default true);
    name      :: String | null;
    value     :: a | true;
  } | AttrSet

  # Decisions

  - Positional list form: `[condition name value]`, value defaults to `true`
  - Kwargs form: uses `__condition`, `__name`, `__value` reserved keys
  - Condition coercion: Booleans used directly; null/empty attrs are false,
    everything else (including `[]`, `""`, `0`) is true
  - When `__name` is given: value defaults to remaining attrs or `true`;
    null values are omitted
  - When `__name` is absent: attrs returned only if value is non-empty attrs;
    `__value` can override this check
  - Reserved keys (`__condition`, `__name`, `__value`) are stripped from output

  # Output

  >`AttrSet`
  : constructed attribute set, or empty `{}` when condition is false

  # Caveats

  - Positional lists with less than 3 elements: missing `value` defaults to `true`
  - `__value = null` with `__name` omits the attribute
  - Empty attrs `{}` without `__name` are dropped (condition is false)

  # Dependencies

  - `attrsets.predicates` - isAttrs
  - `attrsets.construction` - optionalAttrs
  - `lists.access` - elemAt, length
  - `types.predicates` - isBool, isList

  # Type
  ```nix
  asAttrs :: Input -> AttrSet

  Input = AttrSet | [Any]

  NamedForm = {
    __condition :: Bool (default true);
    __name      :: String | null;
    __value     :: a | null;
  } // AttrSet

  PositionalForm = [Bool, String | null, a | true]
  ```

  # Examples

  - `asAttrs { enabled = true; }`

  ```nix
  { enabled = true; }
  ```

  - `asAttrs { __condition = false; enabled = true; }`

  ```nix
  {}
  ```

  - `asAttrs { __name = "enabled"; }`

  ```nix
  { enabled = true; }
  ```

  - `asAttrs { __name = "service"; port = 8080; }`

  ```nix
  { service = { port = 8080; }; }
  ```

  - `asAttrs { __name = "port"; __value = 8080; }`

  ```nix
  { port = 8080; }
  ```

  - `asAttrs { __name = "port"; __value = null; }`

  ```nix
  {}
  ```

  - `asAttrs [true "port" 8080]`

  ```nix
  { port = 8080; }
  ```

  - `asAttrs [true "enabled"]`

  ```nix
  { enabled = true; }
  ```

  - `asAttrs [false "port" (throw "!")]`

  ```nix
  {}
  ```
  */
  asAttrs = arg: let
    isListArg = isList arg;
    isKwargs =
      isAttrs arg
      && (arg ? __condition || arg ? __name || arg ? __value);

    positional = {
      # Extract positional list [ condition name value ]
      condition =
        if isListArg && length arg > 0
        then elemAt arg 0
        else true;
      name =
        if isListArg && length arg > 1
        then elemAt arg 1
        else null;
      value =
        if isListArg && length arg > 2
        then elemAt arg 2
        else null;
    };

    # Auto-coerce condition
    resolved = {
      condition = let
        raw =
          if isListArg
          then positional.condition
          else
            (
              if isKwargs
              then arg.__condition or true
              else true
            );
      in
        if isBool raw
        then raw
        else raw != null && (!isAttrs raw || raw != {});

      name =
        if isListArg
        then positional.name
        else
          (
            if isKwargs
            then arg.__name or null
            else null
          );

      args =
        if isKwargs
        then removeAttrs arg ["__condition" "__name" "__value"]
        else arg;

      value =
        if isListArg
        then
          if length arg > 2
          then positional.value
          else true
        else if isKwargs
        then
          arg.__value or (
            if resolved.args != {}
            then resolved.args
            else if resolved.name != null
            then true
            else resolved.args
          )
        else arg;

      hasValue =
        if resolved.name != null
        then resolved.value != null
        else isAttrs resolved.value && resolved.value != {};
    };
  in
    with resolved;
      optionalAttrs (condition && hasValue) (
        if name != null
        then {"${name}" = value;}
        else args
      );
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
        optionalAttr = {
          trueConditionProducesAttr = mkTest {
            desired = {port = 8080;};
            command = ''optionalAttr true "port" 8080'';
            outcome = optionalAttr true "port" 8080;
          };
          falseConditionProducesEmpty = mkTest {
            desired = {};
            command = ''optionalAttr false "port" 8080'';
            outcome = optionalAttr false "port" 8080;
          };
          nullValueProducesEmpty = mkTest {
            desired = {};
            command = ''optionalAttr true "port" null'';
            outcome = optionalAttr true "port" null;
          };
          emptyAttrsCondition = mkTest {
            desired = {};
            command = ''optionalAttr {} "enabled" true'';
            outcome = optionalAttr {} "enabled" true;
          };
          emptyListValuePreserved = mkTest {
            desired = {after = [];};
            command = ''optionalAttr [] "after" []'';
            outcome = optionalAttr [] "after" [];
          };
          explicitEmptyListFilter = mkTest {
            desired = {};
            command = ''optionalAttr ([] != []) "after" []'';
            outcome = optionalAttr ([] != []) "after" [];
          };
        };

        asAttrs = {
          passThroughAttrs = mkTest {
            desired = {enabled = true;};
            command = ''asAttrs { enabled = true; }'';
            outcome = asAttrs {enabled = true;};
          };
          falseCondition = mkTest {
            desired = {};
            command = ''asAttrs { __condition = false; enabled = true; }'';
            outcome = asAttrs {
              __condition = false;
              enabled = true;
            };
          };
          namedWithDefaultTrue = mkTest {
            desired = {enabled = true;};
            command = ''asAttrs { __name = "enabled"; }'';
            outcome = asAttrs {__name = "enabled";};
          };
          namedWithProvidedValue = mkTest {
            desired = {service = {port = 8080;};};
            command = ''asAttrs { __name = "service"; port = 8080; }'';
            outcome = asAttrs {
              __name = "service";
              port = 8080;
            };
          };
          namedWithValueSupplied = mkTest {
            desired = {port = 8080;};
            command = ''asAttrs { __name = "port"; __value = 8080; }'';
            outcome = asAttrs {
              __name = "port";
              __value = 8080;
            };
          };
          namedWithNullValue = mkTest {
            desired = {};
            command = ''asAttrs { __name = "port"; __value = null; }'';
            outcome = asAttrs {
              __name = "port";
              __value = null;
            };
          };
          positionalNamed = mkTest {
            desired = {port = 8080;};
            command = ''asAttrs [true "port" 8080]'';
            outcome = asAttrs [true "port" 8080];
          };
          positionalDefaultTrue = mkTest {
            desired = {enabled = true;};
            command = ''asAttrs [true "enabled"]'';
            outcome = asAttrs [true "enabled"];
          };
          positionalFalseCondition = mkTest {
            desired = {};
            command = ''asAttrs [false "port" (throw "!")]'';
            outcome = asAttrs [false "port" (throw "disabled")];
          };
        };
      };
  }

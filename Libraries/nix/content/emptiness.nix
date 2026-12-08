{__, __moduleRef, ...}: let
  meta = let
    doc = ''
      # Emptiness [Layer 1]

      Predicates for checking whether a value is considered "empty" for
      defaulting and filtering purposes.

      - `isEmpty`: returns `true` for `null`, whitespace-only strings, empty
        lists, and empty attrsets. Never empty: numbers, booleans, paths,
        functions.
      - `isNotEmpty`: negation of `isEmpty`, convenient for `filter`.

      # Dependencies

      - `lists.predicates`      - isList
      - `attrsets.predicates`   - isAttrs
      - `strings.predicates`    - isString
      - `strings.transformation` - trim
      - `strings.access`        - stringLength
    '';
    functions = {
      inherit isEmpty isNotEmpty;
    };
    exports = {
      local = functions;
      alias = {};
    };
  in {inherit doc exports functions;};

  inherit (__.debug.assertions) mkTest;
  inherit (__.debug.runners) runTests;
  inherit (__.lists.predicates) isList;
  inherit (__.attrsets.predicates) isAttrs;
  inherit (__.strings.predicates) isString;
  inherit (__.strings.transformation) trim;
  inherit (__.strings.access) stringLength;

  /**
  Check if a value is considered "empty" for defaulting purposes.

  # Input

  >`any`
  : the value to test

  # Decisions

  - `null`:             always empty
  - Strings:            empty when `""` or whitespace-only (after `trim`)
  - Lists:              empty when `[]`
  - Attrsets:           empty when `{}`
  - Numbers, booleans, paths, functions: **never** empty

  # Output

  >`bool`
  : `true` if empty, `false` otherwise

  # Caveats

  - Whitespace-only strings include tabs, newlines, and spaces.
  - Paths are never empty (they are not strings).
  - Functions are never empty.

  # Dependencies

  - `lists.predicates`      - isList
  - `attrsets.predicates`   - isAttrs
  - `strings.predicates`    - isString
  - `strings.transformation` - trim
  - `strings.access`        - stringLength

  # Type
  ```nix
  isEmpty :: a -> Bool
  ```

  # Examples

  - `isEmpty null`

  ```nix
  true
  ```

  - `isEmpty ""`

  ```nix
  true
  ```

  - `isEmpty "  "`

  ```nix
  true
  ```

  - `isEmpty []`

  ```nix
  true
  ```

  - `isEmpty {}`

  ```nix
  true
  ```

  - `isEmpty 0`

  ```nix
  false
  ```

  - `isEmpty false`

  ```nix
  false
  ```

  - `isEmpty "hello"`

  ```nix
  false
  ```

  - `isEmpty [1 2 3]`

  ```nix
  false
  ```
  */
  isEmpty = value:
    if value == null
    then true
    else if isString value
    then (value == "") || (stringLength (trim value) == 0)
    else if isList value
    then value == []
    else if isAttrs value
    then value == {}
    else false;

  /**
  Check if a value is not empty. Convenience negation of `isEmpty`.

  # Input

  >`any`
  : the value to test

  # Decisions

  - Returns `!isEmpty value`.

  # Output

  >`bool`
  : `true` if not empty, `false` otherwise

  # Caveats

  - See `isEmpty` for emptiness rules.

  # Dependencies

  - `content.emptiness` - isEmpty

  # Type
  ```nix
  isNotEmpty :: a -> Bool
  ```

  # Examples

  - `isNotEmpty "hello"`

  ```nix
  true
  ```

  - `isNotEmpty 0`

  ```nix
  true
  ```

  - `isNotEmpty false`

  ```nix
  true
  ```

  - `isNotEmpty null`

  ```nix
  false
  ```

  - `isNotEmpty ""`

  ```nix
  false
  ```

  - Common use in filters

  ```nix
  validItems = filter isNotEmpty rawList;
  ```
  */
  isNotEmpty = value: !isEmpty value;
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
        isEmpty = {
          nullIsEmpty = mkTest {
            desired = true;
            command = "isEmpty null";
            outcome = isEmpty null;
          };
          emptyStringIsEmpty = mkTest {
            desired = true;
            command = ''isEmpty ""'';
            outcome = isEmpty "";
          };
          whitespaceIsEmpty = mkTest {
            desired = true;
            command = ''isEmpty "   "'';
            outcome = isEmpty "   ";
          };
          tabsAndNewlinesAreEmpty = mkTest {
            desired = true;
            command = ''isEmpty "\t\n"'';
            outcome = isEmpty "\t\n";
          };
          emptyListIsEmpty = mkTest {
            desired = true;
            command = "isEmpty []";
            outcome = isEmpty [];
          };
          emptyAttrsIsEmpty = mkTest {
            desired = true;
            command = "isEmpty {}";
            outcome = isEmpty {};
          };
          zeroIsNotEmpty = mkTest {
            desired = false;
            command = "isEmpty 0";
            outcome = isEmpty 0;
          };
          falseIsNotEmpty = mkTest {
            desired = false;
            command = "isEmpty false";
            outcome = isEmpty false;
          };
          trueIsNotEmpty = mkTest {
            desired = false;
            command = "isEmpty true";
            outcome = isEmpty true;
          };
          nonEmptyStringIsNotEmpty = mkTest {
            desired = false;
            command = ''isEmpty "hello"'';
            outcome = isEmpty "hello";
          };
          stringWithContentAndSpaceIsNotEmpty = mkTest {
            desired = false;
            command = ''isEmpty "  x  "'';
            outcome = isEmpty "  x  ";
          };
          nonEmptyListIsNotEmpty = mkTest {
            desired = false;
            command = "isEmpty [1 2 3]";
            outcome = isEmpty [1 2 3];
          };
          nonEmptyAttrsIsNotEmpty = mkTest {
            desired = false;
            command = "isEmpty { a = 1; }";
            outcome = isEmpty {a = 1;};
          };
          functionIsNotEmpty = mkTest {
            desired = false;
            command = "isEmpty (x: x)";
            outcome = isEmpty (x: x);
          };
        };

        isNotEmpty = {
          stringIsNotEmpty = mkTest {
            desired = true;
            command = ''isNotEmpty "hello"'';
            outcome = isNotEmpty "hello";
          };
          zeroIsNotEmpty = mkTest {
            desired = true;
            command = "isNotEmpty 0";
            outcome = isNotEmpty 0;
          };
          falseIsNotEmpty = mkTest {
            desired = true;
            command = "isNotEmpty false";
            outcome = isNotEmpty false;
          };
          nullIsEmpty = mkTest {
            desired = false;
            command = "isNotEmpty null";
            outcome = isNotEmpty null;
          };
          emptyStringIsEmpty = mkTest {
            desired = false;
            command = ''isNotEmpty ""'';
            outcome = isNotEmpty "";
          };
          whitespaceIsEmpty = mkTest {
            desired = false;
            command = ''isNotEmpty "  "'';
            outcome = isNotEmpty "  ";
          };
          emptyListIsEmpty = mkTest {
            desired = false;
            command = "isNotEmpty []";
            outcome = isNotEmpty [];
          };
          emptyAttrsIsEmpty = mkTest {
            desired = false;
            command = "isNotEmpty {}";
            outcome = isNotEmpty {};
          };
        };
      };
  }
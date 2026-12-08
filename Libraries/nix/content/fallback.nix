{
  __,
  __moduleRef,
  ...
}: let
  meta = let
    doc = ''
      # Fallback [Layer 1]

      Defaulting helpers for resolving a value when it may be missing or
      empty.

      - `orDefault`: returns the value unless it is empty, otherwise a default
      - `orNull`: returns the value unless it is `null`, otherwise a default
      - `orError`: throws when the value is empty
      - `firstNonEmpty`: first non-empty value from a list, or `null`
      - `mapOrDefault`, `mapOrNull`, `mapOrError`: the mapped variants

      Emptiness rules come from `content.emptiness`, so `null`, whitespace-only
      strings, `[]`, and `{}` count as empty, while `0`, `false`, paths, and
      functions do not.

      # Dependencies

      - `content.emptiness` - isEmpty
      - `debug.module`      - mkModuleDebug
      - `lists.access`      - findFirst
    '';
    functions = {
      inherit
        orDefault
        orNull
        orError
        firstNonEmpty
        mapOrDefault
        mapOrNull
        mapOrError
        ;
    };
    exports = {
      local = functions;
      alias = {};
    };
  in {inherit doc exports functions;};

  inherit (__.content.emptiness) isEmpty;
  inherit (__.debug.module) mkModuleDebug;
  inherit (__.lists.access) findFirst;

  debug = mkModuleDebug __moduleRef;

  /**
  Return `content` if not empty, otherwise `default`.

  The primary defaulting function - covers `null`, `""`, whitespace-only
  strings, `[]`, and `{}`.

  # Input

  >`content`
  : the value to test and return when not empty

  >`default`
  : the value to return when `content` is empty

  # Decisions

  - Emptiness is decided by `isEmpty`, so the rules are shared with the rest
    of the library.
  - `0` and `false` are never empty, so they are returned as-is.
  - `default` is not forced when `content` is non-empty.

  # Output

  >`a`
  : `content` when not empty, otherwise `default`

  # Caveats

  - Whitespace-only strings count as empty, not just `""`.
  - `default` may be of a different type than `content`; the result type is
    the join of both.

  # Dependencies

  - `content.emptiness` - isEmpty

  # Type
  ```nix
  orDefault :: Input -> a

  Input = {
    content :: a;
    default :: a;
  }
  ```

  # Examples

  - `orDefault { content = "hello"; default = "fallback"; }`

  ```nix
  "hello"
  ```

  - `orDefault { content = null; default = "fallback"; }`

  ```nix
  "fallback"
  ```

  - `orDefault { content = ""; default = "fallback"; }`

  ```nix
  "fallback"
  ```

  - `orDefault { content = 0; default = 42; }`

  ```nix
  0
  ```

  - `orDefault { content = false; default = true; }`

  ```nix
  false
  ```
  */
  orDefault = {
    content,
    default,
  }:
    if isEmpty content
    then default
    else content;

  /**
  Return `content` if not null, otherwise `default`.

  Stricter than `orDefault` - only guards against null. Use when you need to
  preserve empty strings, lists, or attrsets.

  # Input

  >`content`
  : the value to test and return when not `null`

  >`default`
  : the value to return when `content` is `null`

  # Decisions

  - Only `null` is replaced; every other value is returned unchanged,
    including `""`, `[]`, and `{}`.
  - `default` is not forced when `content` is not `null`.

  # Output

  >`a`
  : `content` when not `null`, otherwise `default`

  # Caveats

  - Still a null guard, not a validation: a missing-but-empty value passes
    through silently. Use `orError` when that must fail.

  # Type
  ```nix
  orNull :: Input -> a

  Input = {
    content :: a;
    default :: a;
  }
  ```

  # Examples

  - `orNull { content = null; default = "fallback"; }`

  ```nix
  "fallback"
  ```

  - `orNull { content = ""; default = "fallback"; }`

  ```nix
  ""
  ```

  - `orNull { content = []; default = [1]; }`

  ```nix
  []
  ```
  */
  orNull = {
    content,
    default,
  }:
    if content == null
    then default
    else content;

  /**
  Throw if `content` is empty, otherwise return it.

  Use when a value is required and there is no meaningful fallback - makes
  the missing-value failure loud and located rather than silently propagating
  an empty value downstream.

  # Input

  >`content`
  : the required value

  >`message`
  : string describing why the value is required

  # Decisions

  - Emptiness is decided by `isEmpty`, matching `orDefault`.
  - The thrown error is built by `mkModuleDebug.mkError`, so it names the
    module and function that rejected the value.
  - `message` is appended verbatim; it is never inferred from `content`.

  # Output

  >`a`
  : `content` when not empty

  - Throws when `content` is empty.

  # Caveats

  - `0` and `false` are accepted, so a required boolean or count still
    has to be validated separately.
  - The error is thrown eagerly on evaluation, not at construction time.

  # Dependencies

  - `content.emptiness` - isEmpty
  - `debug.module`      - mkModuleDebug

  # Type
  ```nix
  orError :: Input -> a

  Input = {
    content :: a;
    message :: string;
  }
  ```

  # Examples

  - `orError { content = "hello"; message = "hostname is required"; }`

  ```nix
  "hello"
  ```

  - `orError { content = null; message = "hostname is required"; }`

  ```nix
  error: __.content.fallback.orError: hostname is required
  ```

  - `orError { content = ""; message = "hostname is required"; }`

  ```nix
  error: __.content.fallback.orError: hostname is required
  ```
  */
  orError = {
    content,
    message,
  }:
    if isEmpty content
    then
      throw (
        debug.mkError {
          function = "orError";
          inherit message;
        }
      )
    else content;

  /**
  Return the first non-empty value from a list, or null if all are empty.

  Single-arg so stays curried - the list is the whole input.

  # Input

  >`[a]`
  : candidate values, in priority order

  # Decisions

  - Emptiness is decided by `isEmpty`, so `null`, `""`, whitespace-only
    strings, `[]`, and `{}` are skipped.
  - `0`, `false`, paths, and functions are accepted as results.
  - Short-circuits at the first non-empty value.

  # Output

  >`a` or `null`
  : the first candidate that is not empty, `null` when none is

  # Caveats

  - An empty list returns `null`, not an error; pair with `orError` when a
    result is required.
  - Candidates are evaluated lazily up to the first hit.

  # Dependencies

  - `content.emptiness` - isEmpty
  - `lists.access`      - findFirst

  # Type
  ```nix
  firstNonEmpty :: [a] -> a | null
  ```

  # Examples

  - `firstNonEmpty ["" null "hello" "world"]`

  ```nix
  "hello"
  ```

  - `firstNonEmpty [null "" {} []]`

  ```nix
  null
  ```

  - `firstNonEmpty [null 0 1]`

  ```nix
  0
  ```

  - Typical priority chain in a module

  ```nix
  content = firstNonEmpty [
    (env.CUSTOM_VALUE or null)
    (config.userValue or null)
    "built-in-default"
  ];
  ```
  */
  firstNonEmpty = findFirst (value: !isEmpty value) null;

  /**
  Apply `fn` to `content` if non-empty, otherwise return `default`.

  # Input

  >`fn`
  : unary function applied to a non-empty `content`

  >`content`
  : the value to test, and to transform when not empty

  >`default`
  : the value to return when `content` is empty

  # Decisions

  - Emptiness is decided by `isEmpty`, matching `orDefault`.
  - `fn` is only called for a non-empty `content`; `default` is returned
    unchanged otherwise and is never passed through `fn`.

  # Output

  >`b`
  : `fn content` when `content` is not empty, otherwise `default`

  # Caveats

  - `fn` must accept every non-empty value `content` may hold; there is no
    validation before the call.
  - `default` is not forced when `content` is non-empty.

  # Dependencies

  - `content.emptiness` - isEmpty

  # Type
  ```nix
  mapOrDefault :: Input -> b

  Input = {
    fn      :: a -> b;
    content :: a;
    default :: b;
  }
  ```

  # Examples

  - `mapOrDefault { fn = x: x + 1; content = 5; default = 0; }`

  ```nix
  6
  ```

  - `mapOrDefault { fn = x: x + 1; content = null; default = 0; }`

  ```nix
  0
  ```

  - `mapOrDefault { fn = s: s + "!"; content = ""; default = "?"; }`

  ```nix
  "?"
  ```

  - `mapOrDefault { fn = s: s + "!"; content = "hello"; default = "?"; }`

  ```nix
  "hello!"
  ```
  */
  mapOrDefault = {
    fn,
    content,
    default,
  }:
    if isEmpty content
    then default
    else fn content;

  /**
  Apply `fn` to `content` if not null, otherwise return `default`.

  Like `mapOrDefault` but with a null-only guard - empty strings and lists
  are still passed to `fn`.

  # Input

  >`fn`
  : unary function applied to a non-null `content`

  >`content`
  : the value to test, and to transform when not `null`

  >`default`
  : the value to return when `content` is `null`

  # Decisions

  - Only `null` skips `fn`; `""`, `[]`, and `{}` are transformed.
  - `default` is returned as-is and is never passed through `fn`.

  # Output

  >`b`
  : `fn content` when `content` is not `null`, otherwise `default`

  # Caveats

  - `fn` must accept empty values too, unlike `mapOrDefault`.
  - `content` and `default` may have different types; only `content` reaches
    `fn`.

  # Type
  ```nix
  mapOrNull :: Input -> b

  Input = {
    fn      :: a -> b;
    content :: a;
    default :: b;
  }
  ```

  # Examples

  - `mapOrNull { fn = s: s + "!"; content = "hello"; default = "?"; }`

  ```nix
  "hello!"
  ```

  - `mapOrNull { fn = s: s + "!"; content = null; default = "?"; }`

  ```nix
  "?"
  ```

  - `mapOrNull { fn = s: s + "!"; content = ""; default = "?"; }`

  ```nix
  "!"
  ```

  - `mapOrNull { fn = length; content = []; default = -1; }`

  ```nix
  0
  ```
  */
  mapOrNull = {
    fn,
    content,
    default,
  }:
    if content == null
    then default
    else fn content;

  /**
  Apply `fn` to `content` if non-empty, otherwise throw.

  The strict counterpart to `mapOrDefault` - use when the value is required
  for the transformation to make sense and an empty input is always a bug.

  # Input

  >`fn`
  : unary function applied to a non-empty `content`

  >`content`
  : the required value to transform

  >`message`
  : string describing why the value is required

  # Decisions

  - Emptiness is decided by `isEmpty`, matching `orError`.
  - The error is built by `mkModuleDebug.mkError` and names this function.
  - `fn` is only called after `content` passes the emptiness check.

  # Output

  >`b`
  : `fn content` when `content` is not empty

  - Throws when `content` is empty.

  # Caveats

  - `0` and `false` are accepted and passed to `fn`.
  - `message` describes the input, not the `fn` failure; an `fn` error
    surfaces on its own.

  # Dependencies

  - `content.emptiness` - isEmpty
  - `debug.module`      - mkModuleDebug

  # Type
  ```nix
  mapOrError :: Input -> b

  Input = {
    fn      :: a -> b;
    content :: a;
    message :: string;
  }
  ```

  # Examples

  - `mapOrError { fn = x: x + 1; content = 5; message = "required"; }`

  ```nix
  6
  ```

  - `mapOrError { fn = x: x + 1; content = null; message = "required"; }`

  ```nix
  error: __.content.fallback.mapOrError: required
  ```

  - `mapOrError { fn = s: s + "!"; content = ""; message = "required"; }`

  ```nix
  error: __.content.fallback.mapOrError: required
  ```
  */
  mapOrError = {
    fn,
    content,
    message,
  }:
    if isEmpty content
    then
      throw (
        debug.mkError {
          function = "mapOrError";
          inherit message;
        }
      )
    else fn content;
in
  meta.exports.local
  // {
    __docs = meta.doc;
    __rootAliases = meta.exports.alias;
    __tests = let
      inherit (__.debug.assertions) mkTest;
      inherit (__.debug.runners) runTests;
      inherit (__.debug.tracing) tryEval;
      inherit (__.lists.access) length;
    in
      runTests {
        orDefault = {
          returnsValueWhenNonEmpty = mkTest {
            desired = "hello";
            command = ''orDefault { content = "hello"; default = "fallback"; }'';
            outcome = orDefault {
              content = "hello";
              default = "fallback";
            };
          };
          returnsDefaultForNull = mkTest {
            desired = "fallback";
            command = ''orDefault { content = null; default = "fallback"; }'';
            outcome = orDefault {
              content = null;
              default = "fallback";
            };
          };
          returnsDefaultForEmptyString = mkTest {
            desired = "fallback";
            command = ''orDefault { content = ""; default = "fallback"; }'';
            outcome = orDefault {
              content = "";
              default = "fallback";
            };
          };
          returnsDefaultForWhitespace = mkTest {
            desired = "fallback";
            command = ''orDefault { content = "  "; default = "fallback"; }'';
            outcome = orDefault {
              content = "  ";
              default = "fallback";
            };
          };
          returnsDefaultForEmptyList = mkTest {
            desired = "fallback";
            command = "orDefault { content = []; default = \"fallback\"; }";
            outcome = orDefault {
              content = [];
              default = "fallback";
            };
          };
          returnsDefaultForEmptyAttrs = mkTest {
            desired = "fallback";
            command = "orDefault { content = {}; default = \"fallback\"; }";
            outcome = orDefault {
              content = {};
              default = "fallback";
            };
          };
          zeroIsNotEmpty = mkTest {
            desired = 0;
            command = "orDefault { content = 0; default = 42; }";
            outcome = orDefault {
              content = 0;
              default = 42;
            };
          };
          falseIsNotEmpty = mkTest {
            desired = false;
            command = "orDefault { content = false; default = true; }";
            outcome = orDefault {
              content = false;
              default = true;
            };
          };
        };

        orNull = {
          returnsValueWhenNonNull = mkTest {
            desired = "hello";
            command = ''orNull { content = "hello"; default = "fallback"; }'';
            outcome = orNull {
              content = "hello";
              default = "fallback";
            };
          };
          returnsDefaultForNull = mkTest {
            desired = "fallback";
            command = ''orNull { content = null; default = "fallback"; }'';
            outcome = orNull {
              content = null;
              default = "fallback";
            };
          };
          preservesEmptyString = mkTest {
            desired = "";
            command = ''orNull { content = ""; default = "fallback"; }'';
            outcome = orNull {
              content = "";
              default = "fallback";
            };
          };
          preservesEmptyList = mkTest {
            desired = [];
            command = "orNull { content = []; default = [1]; }";
            outcome = orNull {
              content = [];
              default = [1];
            };
          };
          preservesEmptyAttrs = mkTest {
            desired = {};
            command = "orNull { content = {}; default = { a = 1; }; }";
            outcome = orNull {
              content = {};
              default = {
                a = 1;
              };
            };
          };
        };

        orError = {
          returnsValueWhenNonEmpty = mkTest {
            desired = "hello";
            command = ''orError { content = "hello"; message = "required"; }'';
            outcome = orError {
              content = "hello";
              message = "required";
            };
          };
          throwsForNull = mkTest {
            desired = {
              success = false;
              value = false;
            };
            command = ''orError { content = null; message = "required"; }'';
            outcome = tryEval (orError {
              content = null;
              message = "required";
            });
          };
          throwsForEmptyString = mkTest {
            desired = {
              success = false;
              value = false;
            };
            command = ''orError { content = ""; message = "required"; }'';
            outcome = tryEval (orError {
              content = "";
              message = "required";
            });
          };
          throwsForEmptyList = mkTest {
            desired = {
              success = false;
              value = false;
            };
            command = ''orError { content = []; message = "required"; }'';
            outcome = tryEval (orError {
              content = [];
              message = "required";
            });
          };
          zeroDoesNotThrow = mkTest {
            desired = 0;
            command = ''orError { content = 0; message = "required"; }'';
            outcome = orError {
              content = 0;
              message = "required";
            };
          };
          falseDoesNotThrow = mkTest {
            desired = false;
            command = ''orError { content = false; message = "required"; }'';
            outcome = orError {
              content = false;
              message = "required";
            };
          };
        };

        firstNonEmpty = {
          returnsFirstNonEmpty = mkTest {
            desired = "hello";
            command = ''firstNonEmpty ["" null "hello" "world"]'';
            outcome = firstNonEmpty [
              ""
              null
              "hello"
              "world"
            ];
          };
          skipsNullAndEmpty = mkTest {
            desired = "hello";
            command = ''firstNonEmpty [null "" {} [] "hello"]'';
            outcome = firstNonEmpty [
              null
              ""
              {}
              []
              "hello"
            ];
          };
          returnsNullWhenAllEmpty = mkTest {
            desired = null;
            command = ''firstNonEmpty [null "" {} []]'';
            outcome = firstNonEmpty [
              null
              ""
              {}
              []
            ];
          };
          returnsFirstOfMany = mkTest {
            desired = "first";
            command = ''firstNonEmpty ["first" "second"]'';
            outcome = firstNonEmpty [
              "first"
              "second"
            ];
          };
          zeroCountsAsNonEmpty = mkTest {
            desired = 0;
            command = "firstNonEmpty [null 0 1]";
            outcome = firstNonEmpty [
              null
              0
              1
            ];
          };
          falseCountsAsNonEmpty = mkTest {
            desired = false;
            command = "firstNonEmpty [null false true]";
            outcome = firstNonEmpty [
              null
              false
              true
            ];
          };
        };

        mapOrDefault = {
          appliesFnWhenNonEmpty = mkTest {
            desired = 6;
            command = "mapOrDefault { fn = x: x + 1; content = 5; default = 0; }";
            outcome = mapOrDefault {
              fn = x: x + 1;
              content = 5;
              default = 0;
            };
          };
          returnsDefaultForNull = mkTest {
            desired = 0;
            command = "mapOrDefault { fn = x: x + 1; content = null; default = 0; }";
            outcome = mapOrDefault {
              fn = x: x + 1;
              content = null;
              default = 0;
            };
          };
          returnsDefaultForEmptyString = mkTest {
            desired = "?";
            command = ''mapOrDefault { fn = s: s + "!"; content = ""; default = "?"; }'';
            outcome = mapOrDefault {
              fn = s: s + "!";
              content = "";
              default = "?";
            };
          };
          appliesFnToString = mkTest {
            desired = "hello!";
            command = ''mapOrDefault { fn = s: s + "!"; content = "hello"; default = "?"; }'';
            outcome = mapOrDefault {
              fn = s: s + "!";
              content = "hello";
              default = "?";
            };
          };
        };

        mapOrNull = {
          appliesFnWhenNonNull = mkTest {
            desired = "hello!";
            command = ''mapOrNull { fn = s: s + "!"; content = "hello"; default = "?"; }'';
            outcome = mapOrNull {
              fn = s: s + "!";
              content = "hello";
              default = "?";
            };
          };
          returnsDefaultForNull = mkTest {
            desired = "?";
            command = ''mapOrNull { fn = s: s + "!"; content = null; default = "?"; }'';
            outcome = mapOrNull {
              fn = s: s + "!";
              content = null;
              default = "?";
            };
          };
          transformsEmptyString = mkTest {
            desired = "!";
            command = ''mapOrNull { fn = s: s + "!"; content = ""; default = "?"; }'';
            outcome = mapOrNull {
              fn = s: s + "!";
              content = "";
              default = "?";
            };
          };
          transformsEmptyList = mkTest {
            desired = 0;
            command = "mapOrNull { fn = length; content = []; default = -1; }";
            outcome = mapOrNull {
              fn = length;
              content = [];
              default = -1;
            };
          };
        };

        mapOrError = {
          appliesFnWhenNonEmpty = mkTest {
            desired = 6;
            command = ''mapOrError { fn = x: x + 1; content = 5; message = "required"; }'';
            outcome = mapOrError {
              fn = x: x + 1;
              content = 5;
              message = "required";
            };
          };
          throwsForNull = mkTest {
            desired = {
              success = false;
              value = false;
            };
            command = ''mapOrError { fn = x: x + 1; content = null; message = "required"; }'';
            outcome = tryEval (mapOrError {
              fn = x: x + 1;
              content = null;
              message = "required";
            });
          };
          throwsForEmptyString = mkTest {
            desired = {
              success = false;
              value = false;
            };
            command = ''mapOrError { fn = s: s + "!"; content = ""; message = "required"; }'';
            outcome = tryEval (mapOrError {
              fn = s: s + "!";
              content = "";
              message = "required";
            });
          };
          appliesFnToNonEmptyList = mkTest {
            desired = 3;
            command = ''mapOrError { fn = length; content = [1 2 3]; message = "required"; }'';
            outcome = mapOrError {
              fn = length;
              content = [
                1
                2
                3
              ];
              message = "required";
            };
          };
        };
      };
  }

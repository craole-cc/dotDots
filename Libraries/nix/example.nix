{
  __,
  __moduleRef,
  ...
}: let
  meta = let
    doc = ''
      # Builders [Layer 3]

      Composable partition builders for application attribute sets.

      Each builder accepts a `field`, a source `set`, and caller-supplied
      output key names - key names are never hardcoded.  Semantic wrappers
      fix `field` for well-known registry fields (maturity, protocol, scope,
      capability, config, independence, engine).  `mkQuery` composes them
      into a single partitioned view.

      # Doc conventions

      Function docs use these sections, in this order, skipping any that do
      not apply:

      - `# Input`        - what is accepted, using `>` for each shape and `: ` for its fields
      - `# Decisions`    - how inputs are interpreted
      - `# Output`       - what comes back
      - `# Caveats`      - limits and surprises
      - `# Dependencies` - `module` - functions used
      - `# Type`         - a signature, with named types for anything reused
      - `# Examples`     - a command line, then its result

      Cross-references are written `See: _functionName_`, without the path.

      # Dependencies

      - `applications.selection`  - withFlag, withoutFlag, withValue
      - `applications.predicates` - field accessors and membership tests
      - `applications.groups`     - pre-grouped sets consumed by builders
      - `applications.primitives` - low-level field readers
    '';
    functions = {inherit mkBool;};
    exports = {
      local = functions;
      alias = {
        mkBoolExample = mkBool;
      };
    };
  in {
    inherit doc exports functions;
  };

  inherit (__.applications.selection) withFlag withoutFlag;
  inherit (__.debug.format) mkExample;
  inherit (__.debug.module.mkModule __moduleRef) withDoc;
  inherit (__.types.predicates) isAttrs isString;

  /**
  Partition an attribute set into two subsets based on the presence or absence
  of a boolean flag field, exposing them under caller-supplied keys.

  # Input

  >`attrset` with:
  : _field_ - string, the boolean attribute to partition on
  : _trueKey_ - string, output key for items where the flag is set
  : _falseKey_ - string, output key for items where it is not
  : _set_ - attrset of items to partition

  # Decisions

  - Arguments are validated in order: `field`, `trueKey`, `falseKey`, then
    `set`.
  - `trueKey` and `falseKey` must differ, as both write to the output.
  - Each side is built by a selector, not by this function.
  - See: _withFlag_, _withoutFlag_

  # Output

  >`${trueKey}`
  : the items selected by _withFlag_

  >`${falseKey}`
  : the items selected by _withoutFlag_

  - Items keep their original structure.

  # Caveats

  - Output key names come only from the caller, so there is no default to
    fall back on.
  - An empty `set` gives both sides as `{}`.

  # Dependencies

  - `applications.selection` - withFlag, withoutFlag
  - `debug.format`           - mkExample
  - `debug.module`           - withDoc
  - `types.predicates`       - isAttrs, isString

  # Type
  ```nix
  mkBool :: Input -> Result

  Input = {
    field    :: string;
    trueKey  :: string;
    falseKey :: string;       # must differ from trueKey
    set      :: AttrSet;
  }

  Result = { ${trueKey} :: AttrSet; ${falseKey} :: AttrSet; }
  ```

  # Examples

  - `mkBool { field = "active"; trueKey = "running"; falseKey = "stopped"; set = …; }`
  - with `set = { a = { active = true; }; b = { active = false; }; }`

  ```nix
  {
    running = {
      a = {active = true;};
    };
    stopped = {
      b = {active = false;};
    };
  }
  ```
  */
  mkBool = {
    field,
    trueKey,
    falseKey,
    set,
  }:
    if !isString field
    then
      throw (withDoc {
        function = "mkBool";
        message = "field must be a string naming the boolean attribute to partition on";
        signature = "{ field :: string, trueKey :: string, falseKey :: string, set :: AttrSet } -> AttrSet";
        input = field;
        example = mkExample {
          cmd = ''mkBool { field = "active"; trueKey = "on"; falseKey = "off"; set = s; }'';
          res = "{ on = { ... }; off = { ... }; }";
        };
      })
    else if !isString trueKey
    then
      throw (withDoc {
        function = "mkBool";
        message = "trueKey must be a string - it becomes the output attribute name for flag=true items";
        signature = "{ field :: string, trueKey :: string, falseKey :: string, set :: AttrSet } -> AttrSet";
        input = trueKey;
        example = mkExample {
          cmd = ''mkBool { field = "active"; trueKey = "running"; falseKey = "stopped"; set = s; }'';
          res = "{ running = { ... }; stopped = { ... }; }";
        };
      })
    else if !isString falseKey
    then
      throw (withDoc {
        function = "mkBool";
        message = "falseKey must be a string - it becomes the output attribute name for flag=false items";
        signature = "{ field :: string, trueKey :: string, falseKey :: string, set :: AttrSet } -> AttrSet";
        input = falseKey;
        example = mkExample {
          cmd = ''mkBool { field = "active"; trueKey = "running"; falseKey = "stopped"; set = s; }'';
          res = "{ running = { ... }; stopped = { ... }; }";
        };
      })
    else if trueKey == falseKey
    then
      throw (withDoc {
        function = "mkBool";
        message = "trueKey and falseKey must be different strings - they cannot both write to the same output key";
        signature = "{ field :: string, trueKey :: string, falseKey :: string, set :: AttrSet } -> AttrSet";
        input = {inherit trueKey falseKey;};
        example = mkExample {
          cmd = ''mkBool { field = "active"; trueKey = "running"; falseKey = "stopped"; set = s; }'';
          res = "{ running = { ... }; stopped = { ... }; }";
        };
      })
    else if !isAttrs set
    then
      throw (withDoc {
        function = "mkBool";
        message = "set must be an attribute set of items to partition";
        signature = "{ field :: string, trueKey :: string, falseKey :: string, set :: AttrSet } -> AttrSet";
        input = set;
        example = mkExample {
          cmd = ''mkBool { field = "active"; trueKey = "running"; falseKey = "stopped"; set = { a = { active = true; }; }; }'';
          res = "{ running = { a = { active = true; }; }; stopped = { }; }";
        };
      })
    else {
      ${trueKey} = withFlag {inherit field set;};
      ${falseKey} = withoutFlag {inherit field set;};
    };
in
  meta.exports.local
  // {
    __docs = meta.doc;
    __rootAliases = meta.exports.alias;
    __tests = let
      inherit (__.debug.assertions) mkTest;
      inherit (__.debug.runners) runTests;

      apps = {
        alpha = {
          active = true;
          name = "alice";
        };
        beta = {
          active = false;
          name = "bob";
        };
        gamma = {
          active = true;
          name = "carol";
        };
      };

      result = mkBool {
        field = "active";
        trueKey = "running";
        falseKey = "stopped";
        set = apps;
      };
    in
      runTests {
        mkBool = {
          trueKeyContainsFlaggedItems = mkTest {
            desired = true;
            command = "result.running ? alpha && result.running ? gamma";
            outcome = result.running ? alpha && result.running ? gamma;
          };

          falseKeyContainsUnflaggedItems = mkTest {
            desired = true;
            command = "result.stopped ? beta";
            outcome = result.stopped ? beta;
          };

          trueItemsExcludedFromFalseKey = mkTest {
            desired = false;
            command = "result.stopped ? alpha";
            outcome = result.stopped ? alpha;
          };

          falseItemsExcludedFromTrueKey = mkTest {
            desired = false;
            command = "result.running ? beta";
            outcome = result.running ? beta;
          };

          usesCallerSuppliedKeys = mkTest {
            desired = true;
            command = "result ? running && result ? stopped";
            outcome = result ? running && result ? stopped;
          };

          preservesItemStructure = mkTest {
            desired = {
              active = true;
              name = "alice";
            };
            command = "result.running.alpha";
            outcome = result.running.alpha;
          };

          allTrueMakesFalseKeyEmpty = mkTest {
            desired = true;
            command = ''(mkBool { field = "on"; trueKey = "yes"; falseKey = "no"; set = allOn; }).no == {}'';
            outcome = let
              allOn = {
                x = {
                  on = true;
                };
                y = {
                  on = true;
                };
              };
            in
              (mkBool {
                field = "on";
                trueKey = "yes";
                falseKey = "no";
                set = allOn;
              }).no
              == {};
          };

          allFalseMakesTrueKeyEmpty = mkTest {
            desired = true;
            command = ''(mkBool { field = "on"; trueKey = "yes"; falseKey = "no"; set = allOff; }).yes == {}'';
            outcome = let
              allOff = {
                x = {
                  on = false;
                };
                y = {
                  on = false;
                };
              };
            in
              (mkBool {
                field = "on";
                trueKey = "yes";
                falseKey = "no";
                set = allOff;
              }).yes
              == {};
          };

          emptySetProducesBothSidesEmpty = mkTest {
            desired = true;
            command = ''let r = mkBool { field = "active"; trueKey = "running"; falseKey = "stopped"; set = {}; }; in r.running == {} && r.stopped == {}'';
            outcome = let
              r = mkBool {
                field = "active";
                trueKey = "running";
                falseKey = "stopped";
                set = {};
              };
            in
              r.running == {} && r.stopped == {};
          };
        };
      };
  }

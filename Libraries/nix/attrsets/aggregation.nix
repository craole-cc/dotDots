{
  __moduleRef,
  __,
  ...
}: let
  meta = let
    doc = ''
      # Aggregation [Layer 1]

      Attribute-set merging, from shallow pairwise merges to configurable
      deep merges and devShell fragment folding.

      - `merge`: shallow merge, right side wins
      - `mergeWith`: shallow merge with a resolver for colliding keys
      - `mergeDeep`: configurable recursive merge with depth, type, list and
        per-key strategy options
      - `withDefaults`: fill missing keys from a defaults set
      - `mergeSafe`: recursive merge that keeps module-system values atomic
      - `mergeDisjoint`: merge that fails when two sets share a key
      - `recursiveMergeAll`: fold `recursiveUpdate` across a list
      - `mergeShellFragments`, `mkShellFragments`: fold devShell fragments,
        combining `env`, `lib`, `packages`, `shellHook` and `helpEntries`

      # Dependencies

      - `attrsets.access`         - attrNames
      - `attrsets.aggregation`    - intersectAttrs, recursiveUpdate, recursiveUpdateUntil
      - `attrsets.construction`   - listToAttrs
      - `attrsets.transformation` - mapAttrs
      - `debug.module`            - mkModuleDebug, mkFn
      - `lists.aggregation`       - foldl'
      - `lists.transformation`    - unique
      - `types.access`            - typeOf
      - `types.predicates`        - isAttrs, isFunction, isList
    '';
    functions = {
      inherit
        merge
        mergeDeep
        mergeDisjoint
        mergeSafe
        mergeShellFragments
        mergeWith
        mkShellFragments
        recursiveMergeAll
        withDefaults
        ;
    };
    exports = {
      local = functions;
      alias = {
        attrMerge = merge;
        attrMergeWith = mergeWith;
        attrMergeDeep = mergeDeep;
        attrWithDefaults = withDefaults;
      };
    };
  in {inherit doc exports functions;};

  inherit (__.attrsets.access) attrNames;
  inherit (__.attrsets.aggregation) intersectAttrs recursiveUpdate recursiveUpdateUntil;
  inherit (__.attrsets.construction) listToAttrs;
  inherit (__.attrsets.transformation) mapAttrs;
  inherit (__.debug.module) mkFn mkModuleDebug;
  inherit (__.lists.aggregation) foldl';
  inherit (__.lists.transformation) unique;
  inherit (__.types.access) typeOf;
  inherit (__.types.predicates) isAttrs isFunction isList;

  debug = mkModuleDebug __moduleRef;

  /**
  Merge two attrsets, with `override` winning on key conflicts.

  Equivalent to `base // override` but with type guards and a named
  interface that reads clearly at the call site.

  # Input

  >`base`
  : the lower-priority side; validated with `isAttrs`

  >`override`
  : the higher-priority side; validated with `isAttrs`

  # Decisions

  - `base` is validated first, then `override`; each failure names the
    offending argument.
  - The merge is shallow: `override` replaces `base` wholesale on a shared
    key, even when both values are attrsets.
  - `null` on the `override` side counts as a value and replaces the base.

  # Output

  >`AttrSet`
  : the keys of both sets, `override` winning on conflicts

  # Caveats

  - Nested attrsets are replaced, not combined; use `mergeDeep` or
    `mergeSafe` when nesting must survive.
  - `base // override` does not validate key names; only the top-level shapes
    are checked here.

  # Dependencies

  - `debug.module`     - mkModuleDebug, mkFn
  - `types.predicates` - isAttrs

  # Type
  ```nix
  merge :: Input -> AttrSet

  Input = {
    base     :: AttrSet;
    override :: AttrSet;
  }
  ```

  # Examples

  - `merge { base = { a = 1; b = 2; }; override = { b = 99; c = 3; }; }`

  ```nix
  {
    a = 1;
    b = 99;
    c = 3;
  }
  ```

  - An empty override leaves the base intact

  ```nix
  merge { base = { a = 1; }; override = {}; }
  # => { a = 1; }
  ```
  */
  merge = {
    base,
    override,
  }:
    if !isAttrs base
    then
      throw (
        debug.withLoc {
          function = mkFn {
            name = "merge";
            fn = merge;
          };
          message = "base must be an attrset";
          input = base;
        }
      )
    else if !isAttrs override
    then
      throw (
        debug.withLoc {
          function = mkFn {
            name = "merge";
            fn = merge;
          };
          message = "override must be an attrset";
          input = override;
        }
      )
    else base // override;

  /**
  Merge two attrsets using a resolver function for key conflicts.

  The resolver receives `{ key, base, override }` and returns the value
  to use for that key.

  # Input

  >`resolver`
  : function called for each colliding key; validated with `isFunction`

  >`base`
  : the lower-priority side; validated with `isAttrs`

  >`override`
  : the higher-priority side; validated with `isAttrs`

  # Decisions

  - `resolver`, `base` and `override` are validated in that order.
  - The result starts as `base // override`; the resolver runs only for keys
    present in both sets and replaces that value.
  - Non-colliding keys are taken from whichever side has them.

  # Output

  >`AttrSet`
  : the merged set, with colliding keys resolved by `resolver`

  # Caveats

  - Shallow: the resolver sees whole values, so nested attrsets are handed
    over, not recursed into.
  - The resolver is trusted; it must accept every colliding value pair.
  - Errors thrown inside `resolver` propagate without the location context
    added by the other guards.

  # Dependencies

  - `attrsets.transformation` - mapAttrs
  - `debug.module`            - mkModuleDebug, mkFn
  - `types.predicates`        - isAttrs, isFunction

  # Type
  ```nix
  mergeWith :: Input -> AttrSet

  Input = {
    resolver :: { key :: string; base :: a; override :: a; } -> a;
    base     :: AttrSet;
    override :: AttrSet;
  }
  ```

  # Examples

  - Sum conflicting numeric values

  ```nix
  mergeWith {
    resolver = { key, base, override }: base + override;
    base     = { a = 1; b = 2; };
    override = { b = 10; c = 3; };
  }
  # => { a = 1; b = 12; c = 3; }
  ```

  - Concatenate conflicting list values

  ```nix
  mergeWith {
    resolver = { key, base, override }: base ++ override;
    base     = { tags = [ "a" ]; };
    override = { tags = [ "b" ]; };
  }
  # => { tags = [ "a" "b" ]; }
  ```
  */
  mergeWith = {
    resolver,
    base,
    override,
  }:
    if !isFunction resolver
    then
      throw (
        debug.withLoc {
          function = mkFn {
            name = "mergeWith";
            fn = mergeWith;
          };
          message = "resolver must be a function";
          input = resolver;
        }
      )
    else if !isAttrs base
    then
      throw (
        debug.withLoc {
          function = mkFn {
            name = "mergeWith";
            fn = mergeWith;
          };
          message = "base must be an attrset";
          input = base;
        }
      )
    else if !isAttrs override
    then
      throw (
        debug.withLoc {
          function = mkFn {
            name = "mergeWith";
            fn = mergeWith;
          };
          message = "override must be an attrset";
          input = override;
        }
      )
    else
      (base // override)
      // mapAttrs (
        key: value:
          if base ? ${key} && override ? ${key}
          then
            resolver {
              inherit key;
              base = base.${key};
              override = override.${key};
            }
          else value
      ) (base // override);

  /**
  Recursively merge a list of attrsets, or run a configured merge pipeline.

  Nested attrsets are combined deeply. Colliding keys are resolved by a
  per-key strategy when one is configured, otherwise by recursion; everything
  else is handled by `//`, which keeps non-overlapping keys cheap. The pipeline
  can also cap recursion depth and choose how type mismatches, `null`, functions
  and lists are treated.

  # Input

  >`[AttrSet]`
  : sets folded left to right, starting from `{}`

  >`Config` with:
  : `attrs` - list of sets to merge (also accepted as `sets`)
  : `depth` - recursion limit, default `100`
  : `types.mismatch` - `"override"` (default), `"keepBase"`, `"throw"`, or a
    `base: override: value` function
  : `types.allowNullOverride` - when `false`, a `null` on the right keeps the
    left value; default `true`
  : `types.functions` - `"override"` (default), `"compose"`, or `"throw"`
  : `lists.merge` - concatenate colliding lists instead of overriding; default
    `false` (legacy alias: `mergeLists`)
  : `lists.unique` - deduplicate concatenated lists; default `false` (legacy
    alias: `uniqueLists`)
  : `strategies` - attrset of `key -> base: override: value`, applied to
    colliding keys of that name before recursion

  # Decisions

  - A bare list becomes `{ attrs = input; }`; anything else must be an
    attrset with `attrs` or `sets`, or it throws a located error.
  - The list is folded left to right with the deep merge engine, starting
    from `{}`.
  - Two attrsets: non-colliding keys come from `//`, colliding keys recurse
    one level deeper, unless a strategy for that key wins first.
  - Recursion throws once `currentDepth > depth`, reporting the limit and the
    colliding pair.
  - When the right side is `null` and `allowNullOverride` is `false`, the left
    value is kept.
  - Two functions follow `types.functions`: `compose` returns `x: s2 (s1 x)`,
    `throw` fails, `override` keeps the right side.
  - Two lists with `lists.merge`: concatenated, then passed through `unique`
    when `lists.unique` is set.
  - Any remaining type mismatch follows `types.mismatch`, including a custom
    handler function.
  - Same type on both sides (numbers, strings, booleans, paths): the right
    side wins.

  # Output

  >`AttrSet`
  : the deep merge of every input set

  # Caveats

  - `depth` counts collision levels, not every attribute layer; a depth of `0`
    already rejects a collision one level down.
  - A strategy for a key replaces recursion at that key entirely, even when
    both values are attrsets.
  - `lists.unique` has no effect unless `lists.merge` is also set.
  - Unknown config keys are ignored silently, and the legacy aliases are
    checked only when the scoped key is absent.
  - `types.functions` only applies when both sides are functions; a function
    meeting a non-function follows `types.mismatch`.

  # Dependencies

  - `attrsets.aggregation`    - intersectAttrs
  - `attrsets.construction`   - listToAttrs
  - `attrsets.transformation` - mapAttrs
  - `debug.module`            - mkModuleDebug, mkFn
  - `lists.aggregation`       - foldl'
  - `lists.transformation`    - unique
  - `types.access`            - typeOf
  - `types.predicates`        - isAttrs, isFunction, isList

  # Type
  ```nix
  mergeDeep :: ([AttrSet] | Config) -> AttrSet

  Config = {
    attrs        :: [AttrSet];       # also accepted as `sets`
    depth        :: int;             # default 100
    types        :: {
      mismatch          :: "override" | "keepBase" | "throw" | (a -> a -> a);
      allowNullOverride :: bool;     # default true
      functions         :: "override" | "compose" | "throw";
    };
    lists        :: {
      merge  :: bool;                # default false
      unique :: bool;                # default false
    };
    strategies   :: { ${key} :: a -> a -> a; };
  }
  ```

  # Examples

  - Simple list merging

  ```nix
  mergeDeep [
    { a.b = 1; a.c = 2; x = 0; }
    { a.b = 99; y = 1; }
  ]
  # => { a = { b = 99; c = 2; }; x = 0; y = 1; }
  ```

  - Configured merging with type safety, list merging, and a per-key strategy

  ```nix
  mergeDeep {
    depth = 50;
    lists = { merge = true; unique = true; };
    types = { mismatch = "throw"; allowNullOverride = false; functions = "compose"; };
    strategies = {
      extraConfig = base: override: base + "\n" + override;
    };
    attrs = [
      { packages = [ "git" "vim" ]; }
      { packages = [ "curl" "vim" ]; }
    ];
  }
  # => { packages = [ "git" "vim" "curl" ]; }
  ```

  - A depth limit trips on a nested collision

  ```nix
  mergeDeep { depth = 0; attrs = [ { a.b = 1; } { a.b = 2; } ]; }
  # => error: maximum recursion depth of 0 exceeded
  ```
  */
  mergeDeep = input: let
    # Formats exceptions using the framework's debug context
    mkError = message: inputVal:
      debug.withLoc {
        function = mkFn {
          name = "mergeDeep";
          fn = mergeDeep;
        };
        inherit message;
        input = inputVal;
      };

    # Parse inputs: direct list of attrsets or a config attrset
    args =
      if isList input
      then {attrs = input;}
      else if isAttrs input && (input ? attrs || input ? sets)
      then input
      else throw (mkError "expected a list of attrsets or a config set containing an 'attrs' list" input);

    # Structured configuration with clean B2 taxonomy
    _config = {
      depth = args.depth or 100;

      # Scoped type-handling options
      types = {
        mismatch = args.types.mismatch or args.onMismatch or "override"; # "override" | "keepBase" | "throw" | (s1: s2: ...)
        allowNullOverride = args.types.allowNullOverride or true; # bool: set to false to protect existing values from null
        functions = args.types.functions or "override"; # "override" | "compose" | "throw"
      };

      # Scoped list-handling options
      lists = {
        merge = args.lists.merge or args.mergeLists or false; # bool: concatenate lists instead of overriding
        unique = args.lists.unique or args.uniqueLists or false; # bool: deduplicate concatenated lists using lib.unique
      };

      # Custom key-specific strategy functions
      strategies = args.strategies or {};
    };

    # Optimized recursive deep merge engine
    updateWithDepth = currentDepth: s1: s2:
      if currentDepth > _config.depth
      then
        throw (mkError "maximum recursion depth of ${toString _config.depth} exceeded" {
          depth = currentDepth;
          base = s1;
          override = s2;
        })
      else if isAttrs s1 && isAttrs s2
      then let
        # Native C++ intersection: only evaluate keys that exist in BOTH sets
        commonKeys = intersectAttrs s1 s2;

        # Apply full configurable logic ONLY to colliding keys
        mergedCommon = listToAttrs (
          map (key: {
            name = key;
            value =
              if _config.strategies ? ${key}
              then _config.strategies.${key} s1.${key} s2.${key}
              else updateWithDepth (currentDepth + 1) s1.${key} s2.${key};
          }) (attrNames commonKeys)
        );
      in
        # (s1 // s2) handles all non-overlapping keys in C++ instantly;
        # mergedCommon overwrites ONLY the colliding keys with their deep results.
        (s1 // s2) // mergedCommon
      else if (s2 == null) && !_config.types.allowNullOverride
      then s1
      else if isFunction s1 && isFunction s2
      then
        if _config.types.functions == "compose"
        then x: s2 (s1 x)
        else if _config.types.functions == "throw"
        then
          throw (mkError "cannot merge functions without an explicit strategy function" {
            base = s1;
            override = s2;
          })
        else s2
      else if isList s1 && isList s2 && _config.lists.merge
      then let
        combined = s1 ++ s2;
      in
        if _config.lists.unique
        then unique combined
        else combined
      else if (typeOf s1 != typeOf s2)
      then let
        handler = _config.types.mismatch;
      in
        if isFunction handler
        then handler s1 s2
        else if handler == "throw"
        then
          throw (mkError "type mismatch encountered (${typeOf s1} vs ${typeOf s2})" {
            base = s1;
            override = s2;
          })
        else if handler == "keepBase"
        then s1
        else s2 # "override"
      else s2;

    attrsList = args.attrs or args.sets;

    mergeTwo = acc: set:
      if !isAttrs set
      then throw (mkError "expected all elements in 'attrs' to be attrsets, found ${typeOf set}" set)
      else updateWithDepth 0 acc set;
  in
    if !isList attrsList
    then throw (mkError "'attrs' must be a list of attrsets" attrsList)
    else foldl' mergeTwo {} attrsList;

  /**
  Apply defaults: fill in missing keys from `defaults` without overriding
  any keys already present in `attrs`.

  Equivalent to `defaults // attrs`, named for clarity.

  # Input

  >`attrs`
  : the set whose present keys win; validated with `isAttrs`

  >`defaults`
  : the fallback set; validated with `isAttrs`

  # Decisions

  - `attrs` is validated first, then `defaults`.
  - Presence is decided by key existence, not emptiness: a key holding `null`
    still wins over `defaults`.
  - The result is `defaults // attrs`, so it is shallow.

  # Output

  >`AttrSet`
  : every default that `attrs` does not already define

  # Caveats

  - `null` and empty values are not replaced; use `content.fallback` helpers
    for emptiness-aware defaulting.
  - Nested attrsets are replaced, not merged.

  # Dependencies

  - `debug.module`     - mkModuleDebug, mkFn
  - `types.predicates` - isAttrs

  # Type
  ```nix
  withDefaults :: Input -> AttrSet

  Input = {
    attrs    :: AttrSet;
    defaults :: AttrSet;
  }
  ```

  # Examples

  - Present keys win, missing keys are filled

  ```nix
  withDefaults {
    attrs    = { color = "red"; };
    defaults = { color = "blue"; size = "medium"; };
  }
  # => { color = "red"; size = "medium"; }
  ```

  - An empty set takes every default

  ```nix
  withDefaults { attrs = {}; defaults = { color = "blue"; size = "medium"; }; }
  # => { color = "blue"; size = "medium"; }
  ```
  */
  withDefaults = {
    attrs,
    defaults,
  }:
    if !isAttrs attrs
    then
      throw (
        debug.withLoc {
          function = mkFn {
            name = "withDefaults";
            fn = withDefaults;
          };
          message = "attrs must be an attrset";
          input = attrs;
        }
      )
    else if !isAttrs defaults
    then
      throw (
        debug.withLoc {
          function = mkFn {
            name = "withDefaults";
            fn = withDefaults;
          };
          message = "defaults must be an attrset";
          input = defaults;
        }
      )
    else defaults // attrs;

  /**
  Deep-merge a list of attrsets (or a single attrset for curried use),
  recursing into plain nested attrsets but treating module-system values
  (anything tagged with `_type`, e.g. `mkIf`, `mkMerge`, `mkOverride`,
  option declarations) as atomic: the right side wins on conflict.

  Unlike `mergeDeep`, `mergeSafe` never recurses into a module value
  (its `contents` are opaque) and treats a plain empty `{}` on the
  right as neutral - so a default `{}` (e.g. VS Code feature
  `settings = {}`) never clobbers an accumulated `mkMerge [...]` value.

  # Input

  >`[AttrSet]`
  : sets folded left to right

  >`AttrSet`
  : a single set, merged against `{}` for curried use

  # Decisions

  - No shape validation runs; a list is folded, anything else is treated as
    one value against `{}`.
  - Recursion into a pair stops - letting the right side win - when either
    side is not an attrset, when the right side has `_type`, or when the left
    side has `_type` and the right side is a non-empty attrset.
  - An empty right-side attrset against a `_type` value is neutral, so the
    module value survives.
  - This is `recursiveUpdateUntil` with the stop condition above, folded from
    `{}`.

  # Output

  >`AttrSet`
  : the merged set, with module values preserved atomically

  # Caveats

  - The rule depends entirely on the `_type` tag; an untagged value that
    behaves like a module value is merged structurally.
  - A non-empty plain attrset on the right replaces a module value whole.
  - A non-list, non-attrset input is not rejected; it is merged as a value.
  - An empty list returns `{}` silently.

  # Dependencies

  - `attrsets.access`      - attrNames
  - `attrsets.aggregation` - recursiveUpdateUntil
  - `lists.aggregation`    - foldl'
  - `types.predicates`     - isAttrs

  # Type
  ```nix
  mergeSafe :: [AttrSet] | AttrSet -> AttrSet
  ```

  # Examples

  - Plain attrsets deep-merge recursively

  ```nix
  mergeSafe [ { a.b = 1; } { a.c = 2; } ]
  # => { a = { b = 1; c = 2; }; }
  ```

  - Module values survive an empty `{}` on the right

  ```nix
  mergeSafe [
    { x = { _type = "merge"; contents = [ { a = 1; } ]; }; }
    { x = {}; }
  ]
  # => { x = { _type = "merge"; contents = [ { a = 1; } ]; }; }
  ```

  - A non-empty plain attrset on the right still wins atomically

  ```nix
  mergeSafe [
    { x = { _type = "merge"; contents = [ { a = 1; } ]; }; }
    { x = { b = 2; }; }
  ]
  # => { x = { b = 2; }; }
  ```

  - A module value on the right replaces whatever was there

  ```nix
  mergeSafe [
    { x = { a = 1; }; }
    { x = { _type = "merge"; contents = [ { b = 2; } ]; }; }
  ]
  # => { x = { _type = "merge"; contents = [ { b = 2; } ]; }; }
  ```
  */
  mergeSafe = let
    baseMatcher = recursiveUpdateUntil (
      _path: left: right:
        !(isAttrs left && isAttrs right)
        || (right ? _type)
        || (left ? _type && attrNames right != [])
    );
  in
    args:
      if isList args
      then foldl' baseMatcher {} args
      else baseMatcher args;

  /**
  Merge attribute sets, refusing silent overrides between them.

  # Input

  >`context`
  : label used in the overlap message

  >`sets`
  : list of attrsets, folded left to right with `mergeSafe`

  # Decisions

  - Before each merge, the key intersection of the accumulated set and the
    next set is computed; a non-empty overlap trips the guard.
  - Non-overlapping keys are merged with `mergeSafe`, so `_type` rules apply.
  - Starts from `{}`, so the first set merges against nothing.

  # Output

  >`AttrSet`
  : the merged set, with every key contributed by exactly one input

  # Caveats

  - The failure is a bare `assert` message, not a located debug error:
    `"<context>: overlapping keys: <toString overlap>"`.
  - `toString` on the overlap list concatenates elements without separators,
    so `["a" "b"]` reads `ab`.
  - Neither `context` nor `sets` is validated; a non-list `sets` fails inside
    `foldl'`.
  - The guard only compares top-level keys; nested overlaps are resolved by
    `mergeSafe`.

  # Dependencies

  - `attrsets.access`      - attrNames
  - `attrsets.aggregation` - intersectAttrs, mergeSafe
  - `lists.aggregation`    - foldl'

  # Type
  ```nix
  mergeDisjoint :: Input -> AttrSet

  Input = {
    context :: string;
    sets    :: [AttrSet];
  }
  ```

  # Examples

  - Disjoint sets merge normally

  ```nix
  mergeDisjoint { context = "aliases"; sets = [ { a = 1; } { b = 2; }; ] }
  # => { a = 1; b = 2; }
  ```

  - A shared key fails the guard

  ```nix
  mergeDisjoint { context = "aliases"; sets = [ { a = 1; } { a = 2; }; ] }
  # => error: aliases: overlapping keys: a
  ```
  */
  mergeDisjoint = {
    context,
    sets,
  }:
    foldl' (
      merged: current: let
        overlap = attrNames (intersectAttrs merged current);
      in
        assert (overlap == [])
        || throw "${context}: overlapping keys: ${toString overlap}";
          mergeSafe [merged current]
    ) {}
    sets;

  /**
  Deep-merge a list of attrsets, left-to-right, combining nested attrsets
  recursively instead of the shallow last-wins semantics of `//`/`foldl' (//)`.

  Equivalent to folding `recursiveUpdate` across `sets`, provided purely as
  the list-oriented counterpart to the pairwise `recursiveUpdate` - useful
  wherever more than two module/config fragments need combining without a
  later one silently clobbering an earlier one's nested keys (e.g. combining
  several modules that each contribute their own `env` attrset).

  # Input

  >`[AttrSet]`
  : sets to merge, in priority order (later wins on scalar key conflicts,
    recursively)

  # Decisions

  - Starts from `{}` and folds `recursiveUpdate` left to right.
  - Attrsets on both sides merge recursively; any other pair is replaced by
    the right side.

  # Output

  >`AttrSet`
  : the deep merge of every set in the list

  # Caveats

  - No validation: a non-list fails inside `foldl'`, and a non-attrset
    element fails inside `recursiveUpdate`.
  - `recursiveUpdate` only recurses into attrsets, so lists and other values
    are always replaced, not concatenated.

  # Dependencies

  - `attrsets.aggregation` - recursiveUpdate
  - `lists.aggregation`    - foldl'

  # Type
  ```nix
  recursiveMergeAll :: [AttrSet] -> AttrSet
  ```

  # Examples

  - Nested `env` attrsets combine instead of replacing each other

  ```nix
  recursiveMergeAll [ { env = { A = 1; }; } { env = { B = 2; }; } ]
  # => { env = { A = 1; B = 2; }; }
  ```

  - Later scalars win, earlier nested keys survive

  ```nix
  recursiveMergeAll [ { a.b = 1; } { a.c = 2; a.b = 9; } ]
  # => { a = { b = 9; c = 2; }; }
  ```
  */
  recursiveMergeAll = sets: foldl' recursiveUpdate {} sets;

  /**
  Deep-merge two devShell-fragment attrsets, combining `env`, `lib`,
  `packages`, `shellHook`, and `helpEntries` instead of replacing them.

  Private helper for `mergeShellFragments`; not exported.

  Unlike `mergeShellFragments`, this does NOT strip `lib` - it is the
  step function for folding fragments where each subsequent fragment
  still needs to read the accumulated `lib` (e.g. `get`/`set`/`tag`
  helpers) via its own args. Use `mergeShellFragments` (which calls
  this internally and strips `lib` at the end) once folding is done
  and the result is headed to `mkShell`.

  # Input

  >`a`
  : the accumulated fragment

  >`b`
  : the next fragment

  # Decisions

  - `env` and `lib` are deep-merged with `recursiveUpdate`.
  - `packages` and `helpEntries` are concatenated.
  - `shellHook` is `a.shellHook` + `"\n"` + `b.shellHook`, missing hooks
    treated as `""`.
  - Every other key keeps ordinary last-wins `//` semantics.

  # Output

  >`AttrSet`
  : the combined fragment, still carrying `lib`

  # Caveats

  - The `shellHook` join always inserts the separator, so two hookless
    fragments produce `"\n"`.
  - No validation runs; both arguments must already be attrsets.

  # Dependencies

  - `attrsets.aggregation` - recursiveUpdate

  # Type
  ```nix
  mergeAccumulate :: AttrSet -> AttrSet -> AttrSet
  ```

  # Examples

  - Fragments contribute to the same keys

  ```nix
  mergeAccumulate { env.A = "1"; } { env.B = "2"; packages = [ "git" ]; }
  # => { env = { A = "1"; B = "2"; }; lib = {}; packages = [ "git" ]; shellHook = "\n"; helpEntries = []; }
  ```

  - Hooks are appended with a newline

  ```nix
  (mergeAccumulate { shellHook = "echo a"; } { shellHook = "echo b"; }).shellHook
  # => "echo a\necho b"
  ```
  */
  mergeAccumulate = a: b:
    (a // b)
    // {
      env = recursiveUpdate (a.env or {}) (b.env or {});
      lib = recursiveUpdate (a.lib or {}) (b.lib or {});
      packages = (a.packages or []) ++ (b.packages or []);
      shellHook = (a.shellHook or "") + "\n" + (b.shellHook or "");
      helpEntries = (a.helpEntries or []) ++ (b.helpEntries or []);
    };

  # TODO: Update hermes to use mkShellFragments instead of mergeShellFragments, so that each fragment can see the accumulated lib and env from previous fragments. Then we can remove mergeShellFragments and mergeAccumulate and just use mkShellFragments with a single call.
  /**
  Fold a list of already-imported devShell fragments, combining their
  contributions, and strip `lib` from the result.

  Uses the same key rules as `mergeAccumulate`: `env` and `lib` deep-merge,
  `packages` and `helpEntries` concatenate, `shellHook` gains a newline
  separator per step, and every other key is last-wins. `lib` is dropped at
  the end because `mkShell`/`mkDerivation` environments accept only strings,
  booleans, integers and derivations.

  # Input

  >`fragments`
  : list of fragment attrsets, in merge order (later wins for unlisted keys)

  # Decisions

  - Starts from `{}` and folds `mergeAccumulate` across the list.
  - `lib` is removed from the final result with `removeAttrs`.

  # Output

  >`AttrSet`
  : the combined fragment, without `lib`

  # Caveats

  - The `shellHook` separator is added on every step, including when both
    sides are empty: a single hookless fragment yields `"\n"` and two yield
    `"\n\n"`. Fragments are appended verbatim, so no trailing newline is
    added.
  - No validation runs; every entry must already be an attrset.
  - A fragment cannot read `lib` from a later fragment; only earlier
    contributions are visible while folding.

  # Dependencies

  - `attrsets.aggregation` - mergeAccumulate
  - `lists.aggregation`    - foldl'

  # Type
  ```nix
  mergeShellFragments :: [AttrSet] -> AttrSet
  ```

  # Examples

  - Environment contributions merge

  ```nix
  mergeShellFragments [ { env = { A = "1"; }; } { env = { B = "2"; }; } ]
  # => { env = { A = "1"; B = "2"; }; helpEntries = []; packages = []; shellHook = "\n\n"; }
  ```

  - Hooks are joined with a newline

  ```nix
  mergeShellFragments [ { shellHook = "echo one"; } { shellHook = "echo two"; } ]
  # => { env = {}; helpEntries = []; packages = []; shellHook = "\necho one\necho two"; }
  ```

  - A single hookless fragment still yields a separator

  ```nix
  mergeShellFragments [ { env.A = "1"; } ]
  # => { env = { A = "1"; }; helpEntries = []; packages = []; shellHook = "\n"; }
  ```
  */
  mergeShellFragments = fragments:
    removeAttrs (foldl' mergeAccumulate {} fragments) ["lib"];

  /**
  Build a devShell by folding a list of fragment directories, each
  imported with the accumulated result of every fragment before it
  merged into its args - so fragment N can read env/lib/packages/etc.
  contributed by fragments 0..N-1 without the caller manually wiring
  each fragment's dependencies by hand.

  Four keys are combined instead of replaced across the fold, so a
  later fragment never silently erases an earlier one's contribution:
  - `env` is deep-merged (`recursiveUpdate`)
  - `lib` is deep-merged (`recursiveUpdate`) - each fragment's local
    helpers (e.g. get/set/tag), readable by every fragment after it,
    but stripped from the final result since `env` must contain only
    strings/bools/ints/derivations for `mkShell`/`mkDerivation`
  - `packages` is concatenated
  - `shellHook` is concatenated with a newline separator
  - `helpEntries` is concatenated

  Every other key keeps ordinary last-wins `//` semantics.

  # Input

  >`dirs`
  : list of paths, each importable as `path (args // accumulatedSoFar)`,
    in dependency order - a fragment can only see fragments listed
    before it, never after

  >`args`
  : base args passed to every fragment (pkgs, __, env, etc.)

  # Decisions

  - Folds over `dirs`, importing `dir` with `recursiveUpdate args acc`, so
    the fragment sees everything contributed so far.
  - The same merge rules as `mergeAccumulate` are applied inline (kept as a
    local copy pending the TODO above).
  - `lib` is removed from the final result.

  # Output

  >`AttrSet`
  : the folded fragment, without `lib`

  # Caveats

  - A fragment's `lib` helpers are closures created when that fragment was
    imported; they see that fragment's own args, not the final accumulator.
    Reading accumulated `env` directly works, calling an earlier fragment's
    helper does not.
  - The `shellHook` separator is added on every step, including when both
    sides are empty: two hookless fragments yield `"\n\n"`.
  - Every `dirs` entry must be importable as a function; a plain attrset
    module is called with args and fails.
  - `args` is merged under the accumulator, so accumulated keys win on
    conflicts.

  # Dependencies

  - `attrsets.aggregation` - recursiveUpdate
  - `lists.aggregation`    - foldl'

  # Type
  ```nix
  mkShellFragments :: Input -> AttrSet

  Input = {
    dirs :: [Path];
    args :: AttrSet;
  }
  ```

  # Examples

  - `base` contributes `env.A = "1"`, a package and a hook; `tools` reads
    that env with `env.A + "!"`

  ```nix
  mkShellFragments {
    dirs = [ ./fragments/base ./fragments/tools ];
    args = {};
  }
  # => {
  #   env = { A = "1"; B = "1!"; };
  #   helpEntries = [];
  #   packages = [ "git" "curl" ];
  #   shellHook = "\necho a\necho b";
  # }
  ```
  */
  mkShellFragments = {
    dirs,
    args,
  }: let
    merge = a: b:
      (a // b)
      // {
        env = recursiveUpdate (a.env or {}) (b.env or {});
        lib = recursiveUpdate (a.lib or {}) (b.lib or {});
        packages = (a.packages or []) ++ (b.packages or []);
        shellHook = (a.shellHook or "") + "\n" + (b.shellHook or "");
        helpEntries = (a.helpEntries or []) ++ (b.helpEntries or []);
      };

    built =
      foldl' (acc: dir: let
        fragment = import dir (recursiveUpdate args acc);
      in
        merge acc fragment)
      {}
      dirs;
  in
    removeAttrs built ["lib"];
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
        merge = {
          overrideWins = mkTest {
            desired = {
              a = 1;
              b = 99;
              c = 3;
            };
            command = "merge { base = { a = 1; b = 2; }; override = { b = 99; c = 3; }; }";
            outcome = merge {
              base = {
                a = 1;
                b = 2;
              };
              override = {
                b = 99;
                c = 3;
              };
            };
          };
          emptyOverride = mkTest {
            desired = {
              a = 1;
            };
            command = "merge { base = { a = 1; }; override = {}; }";
            outcome = merge {
              base = {
                a = 1;
              };
              override = {};
            };
          };
        };

        mergeWith = {
          sumsConflicts = mkTest {
            desired = {
              a = 1;
              b = 12;
              c = 3;
            };
            command = "mergeWith { resolver = { base, override, ... }: base + override; base = { a = 1; b = 2; }; override = { b = 10; c = 3; }; }";
            outcome = mergeWith {
              resolver = {
                base,
                override,
                ...
              }:
                base + override;
              base = {
                a = 1;
                b = 2;
              };
              override = {
                b = 10;
                c = 3;
              };
            };
          };
          concatenatesLists = mkTest {
            desired = {
              tags = [
                "a"
                "b"
              ];
            };
            command = ''mergeWith { resolver = { base, override, ... }: base ++ override; base = { tags = ["a"]; }; override = { tags = ["b"]; }; }'';
            outcome = mergeWith {
              resolver = {
                base,
                override,
                ...
              }:
                base ++ override;
              base = {
                tags = ["a"];
              };
              override = {
                tags = ["b"];
              };
            };
          };
        };

        mergeDeep = {
          preservesUnconflicted = mkTest {
            desired = {
              a = {
                b = 99;
                c = 2;
              };
              x = 0;
              y = 1;
            };
            command = "mergeDeep [ { a.b = 1; a.c = 2; x = 0; } { a.b = 99; y = 1; } ]";
            outcome = mergeDeep [
              {
                a.b = 1;
                a.c = 2;
                x = 0;
              }
              {
                a.b = 99;
                y = 1;
              }
            ];
          };
        };

        withDefaults = {
          existingKeyUnchanged = mkTest {
            desired = {
              color = "red";
              size = "medium";
            };
            command = ''withDefaults { attrs = { color = "red"; }; defaults = { color = "blue"; size = "medium"; }; }'';
            outcome = withDefaults {
              attrs = {
                color = "red";
              };
              defaults = {
                color = "blue";
                size = "medium";
              };
            };
          };
          missingKeyFilled = mkTest {
            desired = {
              color = "blue";
              size = "medium";
            };
            command = ''withDefaults { attrs = {}; defaults = { color = "blue"; size = "medium"; }; }'';
            outcome = withDefaults {
              attrs = {};
              defaults = {
                color = "blue";
                size = "medium";
              };
            };
          };
        };

        mergeShellFragments = {
          envDeepMerges = mkTest {
            desired = {
              env = {
                A = "1";
                B = "2";
              };
              packages = [];
              shellHook = "\n\n";
              helpEntries = [];
            };
            command = ''mergeShellFragments [ {env = {A = "1";};} {env = {B = "2";};} ]'';
            outcome = mergeShellFragments [
              {env = {A = "1";};}
              {env = {B = "2";};}
            ];
          };

          packagesConcatenate = mkTest {
            desired = {
              env = {};
              packages = ["a" "b"];
              shellHook = "\n\n";
              helpEntries = [];
            };
            command = ''mergeShellFragments [ {packages = ["a"];} {packages = ["b"];} ]'';
            outcome = mergeShellFragments [
              {packages = ["a"];}
              {packages = ["b"];}
            ];
          };

          shellHookConcatenatesWithNewline = mkTest {
            desired = {
              env = {};
              packages = [];
              shellHook = "\necho one\necho two";
              helpEntries = [];
            };
            command = ''mergeShellFragments [ {shellHook = "echo one";} {shellHook = "echo two";} ]'';
            outcome = mergeShellFragments [
              {shellHook = "echo one";}
              {shellHook = "echo two";}
            ];
          };

          helpEntriesConcatenate = mkTest {
            desired = {
              env = {};
              packages = [];
              shellHook = "\n\n";
              helpEntries = [
                {command = "a";}
                {command = "b";}
              ];
            };
            command = ''mergeShellFragments [ {helpEntries = [{command = "a";}];} {helpEntries = [{command = "b";}];} ]'';
            outcome = mergeShellFragments [
              {helpEntries = [{command = "a";}];}
              {helpEntries = [{command = "b";}];}
            ];
          };

          libMergesButNeverSurfaces = mkTest {
            desired = {
              env = {};
              packages = [];
              shellHook = "\n\n";
              helpEntries = [];
            };
            command = ''mergeShellFragments [ {lib = {get = x: x;};} {lib = {tag = x: x;};} ]'';
            outcome = mergeShellFragments [
              {lib = {get = x: x;};}
              {lib = {tag = x: x;};}
            ];
          };

          otherKeysLastWins = mkTest {
            desired = {
              env = {};
              packages = [];
              shellHook = "\n\n";
              helpEntries = [];
              description = "second";
            };
            command = ''mergeShellFragments [ {description = "first";} {description = "second";} ]'';
            outcome = mergeShellFragments [
              {description = "first";}
              {description = "second";}
            ];
          };
        };

        mergeSafe = {
          plainDeepMerges = mkTest {
            desired = {
              a = {
                b = 1;
                c = 2;
              };
            };
            command = "mergeSafe [ { a.b = 1; } { a.c = 2; } ]";
            outcome = mergeSafe [{a.b = 1;} {a.c = 2;}];
          };

          moduleValueSurvivesEmpty = mkTest {
            # regression: `{}` on the right must not clobber a module value
            desired = {
              x = {
                _type = "merge";
                contents = [{a = 1;}];
              };
            };
            command = "mergeSafe [ { x = { _type = \"merge\"; contents = [ { a = 1; } ]; }; } { x = {}; } ]";
            outcome = mergeSafe [
              {
                x = {
                  _type = "merge";
                  contents = [{a = 1;}];
                };
              }
              {x = {};}
            ];
          };

          plainNonEmptyStillWinsAtomically = mkTest {
            desired = {x = {b = 2;};};
            command = "mergeSafe [ { x = { _type = \"merge\"; contents = [ { a = 1; } ]; }; } { x = { b = 2; }; } ]";
            outcome = mergeSafe [
              {
                x = {
                  _type = "merge";
                  contents = [{a = 1;}];
                };
              }
              {x = {b = 2;};}
            ];
          };

          moduleValueOnRightWins = mkTest {
            desired = {
              x = {
                _type = "merge";
                contents = [{b = 2;}];
              };
            };
            command = "mergeSafe [ { x = { a = 1; }; } { x = { _type = \"merge\"; contents = [ { b = 2; } ]; }; } ]";
            outcome = mergeSafe [
              {x = {a = 1;};}
              {
                x = {
                  _type = "merge";
                  contents = [{b = 2;}];
                };
              }
            ];
          };
        };
      };
  }

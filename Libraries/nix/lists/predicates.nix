{
  __moduleRef,
  _,
  lib,
  ...
}: let
  inherit (_.strings.generators) toList;
  inherit (_.strings.transform) toLower;
  inherit (_.debug.module) mkModuleDebug;
  inherit (_.debug.format) mkExample;
  inherit (_.debug.assertions) mkTest mkTest';
  inherit (_.debug.runners) runTests;
  inherit (lib.lists) all any elem filter foldl' head length sort tail;
  inherit (lib.attrsets) attrValues isAttrs;
  inherit (lib.strings) stringLength;

  _debug = mkModuleDebug __moduleRef;

  /**
  Check whether a value is a list.

  # Type
  ```nix
  isList :: any -> bool
  ```

  # Examples
  ```nix
  isList []         # => true
  isList ["a" "b"]  # => true
  isList "foo"      # => false
  ```
  */
  isList = lib.lists.isList;

  /**
  Generate a membership checking function for a normalized list.

  When exact = false, performs case-insensitive comparison by normalizing
  both the check list and tested elements to lowercase.

  # Type
  ```nix
  mkCheckList :: { check :: a | [a], exact :: Bool } -> (a -> Bool)
  ```

  # Examples
  ```nix
  isMember = mkCheckList { check = ["foo" "bar"]; };
  isMember "foo"  # => true
  isMember "FOO"  # => true (case-insensitive by default)
  isMember "baz"  # => false
  ```
  */
  mkCheckList = {
    check,
    exact ? false,
  }: let
    checkList = toList check;
    normalizedList =
      if exact
      then checkList
      else map toLower checkList;
  in
    if !(isList checkList)
    then
      throw (_debug.withDoc {
        function = "mkCheckList";
        message = "check must be a value or list of values";
        signature = "{ check :: a | [a], exact :: Bool } -> (a -> Bool)";
        input = check;
        example = mkExample {
          cmd = ''mkCheckList { check = ["foo" "bar"]; }'';
          res = "(a -> Bool)";
        };
      })
    else if exact
    then (e: e != null && elem e normalizedList)
    else (e: e != null && elem (toLower e) normalizedList);

  /**
  Check if any input elements are members of the allowed list.

  Returns true if ANY element from `value` is found in `check`.

  # Type
  ```nix
  checkMembership :: { value :: a | [a], check :: a | [a], exact :: Bool } -> Bool
  ```

  # Examples
  ```nix
  checkMembership { value = "foo"; check = ["foo" "bar"]; }           # => true
  checkMembership { value = ["foo" "bar"]; check = ["foo" "baz"]; }   # => true
  checkMembership { value = "FOO"; check = ["foo"]; exact = false; }  # => true
  checkMembership { value = "FOO"; check = ["foo"]; exact = true; }   # => false
  ```
  */
  checkMembership = {
    value,
    check,
    exact ? false,
  }:
    any (mkCheckList {inherit check exact;}) (toList value);

  /**
  Count how many elements from `value` are found in `check`.

  # Type
  ```nix
  countMatches :: { value :: a | [a], check :: a | [a], exact :: Bool } -> Int
  ```

  # Examples
  ```nix
  countMatches { value = ["foo" "bar"]; check = ["foo" "baz"]; }  # => 1
  countMatches { value = ["foo" "bar"]; check = ["foo" "bar"]; }  # => 2
  countMatches { value = ["FOO" "Bar"]; check = ["foo" "bar"]; }  # => 2
  ```
  */
  countMatches = {
    value,
    check,
    exact ? false,
  }:
    length (filter (mkCheckList {inherit check exact;}) (toList value));

  /**
  Check if any value(s) exist in the check list (case-insensitive).

  # Examples
  ```nix
  isIn "foo" ["foo" "bar"]          # => true
  isIn "FOO" ["foo" "bar"]          # => true
  isIn ["foo" "qux"] ["foo" "bar"]  # => true (foo matches)
  ```
  */
  isIn = value: check:
    checkMembership {
      inherit value check;
      exact = false;
    };

  has = isIn;

  /**
  Check if any value(s) exist in the check list (case-sensitive).

  # Examples
  ```nix
  isInExact "foo" ["foo" "bar"]          # => true
  isInExact "FOO" ["foo" "bar"]          # => false
  isInExact ["FOO" "bar"] ["foo" "bar"]  # => true (bar matches)
  ```
  */
  isInExact = value: check:
    checkMembership {
      inherit value check;
      exact = true;
    };

  /**
  Check if at least `count` elements from `value` are in `check` (case-insensitive).

  # Examples
  ```nix
  hasAtLeast ["foo" "bar"] ["foo" "bar" "baz"] 2  # => true
  hasAtLeast ["foo" "bar"] ["foo" "baz"] 2        # => false
  ```
  */
  hasAtLeast = value: check: count:
    countMatches {inherit value check;} >= count;

  /**
  Check if at least `count` elements from `value` are in `check` (case-sensitive).
  */
  hasAtLeastExact = value: check: count:
    countMatches {
      inherit value check;
      exact = true;
    }
    >= count;

  /**
  Check if at most `count` elements from `value` are in `check` (case-insensitive).

  Requires at least one match to return true.

  # Examples
  ```nix
  hasAtMost ["foo" "bar"] ["foo" "baz"] 1        # => true  (1 match)
  hasAtMost ["foo" "bar"] ["foo" "bar"] 1        # => false (2 matches > 1)
  hasAtMost ["foo" "bar"] ["baz" "qux"] 5        # => false (0 matches)
  ```
  */
  hasAtMost = value: check: count: let
    matches = countMatches {inherit value check;};
  in
    matches >= 1 && matches <= count;

  /**
  Check if at most `count` elements from `value` are in `check` (case-sensitive).

  Requires at least one match to return true.
  */
  hasAtMostExact = value: check: count: let
    matches = countMatches {
      inherit value check;
      exact = true;
    };
  in
    matches >= 1 && matches <= count;

  /**
  Check if all elements from `value` are in `check` (case-insensitive).

  # Examples
  ```nix
  hasAll ["foo" "bar"] ["foo" "bar" "baz"]  # => true
  hasAll ["foo" "qux"] ["foo" "bar"]        # => false
  hasAll "foo" ["foo" "bar"]                # => true
  ```
  */
  hasAll = value: check:
    all (mkCheckList {
      inherit check;
      exact = false;
    }) (toList value);

  /**
  Check if all elements from `value` are in `check` (case-sensitive).

  # Examples
  ```nix
  hasAllExact ["foo" "bar"] ["foo" "bar" "baz"]  # => true
  hasAllExact ["foo" "Bar"] ["foo" "bar"]        # => false
  ```
  */
  hasAllExact = value: check:
    all (mkCheckList {
      inherit check;
      exact = true;
    }) (toList value);

  /**
  Find the most frequent item in a list, with optional tie-breaking.

  Returns `null` for an empty list. When multiple items share the highest
  frequency, the tie is broken by `options.tiebreaker` (a function taking
  two candidates and returning the preferred one) or `options.compareItems`
  (a comparator returning -1/0/1, sorts candidates and picks the first).
  If neither is supplied the first tied item in traversal order is returned.

  # Type
  ```nix
  mostFrequent :: [a] -> { tiebreaker? :: (a -> a -> a), compareItems? :: (a -> a -> Int) } -> a | null
  ```

  # Examples
  ```nix
  mostFrequent ["a" "b" "b" "a"] {}
  # => "a" or "b" (traversal order)

  mostFrequent ["a" "b" "b" "a"] {
    compareItems = a: b: if a < b then -1 else if a > b then 1 else 0;
  }
  # => "a"  (alphabetically first)

  mostFrequent ["abc" "ab" "abc" "ab"] {
    tiebreaker = a: b: if stringLength a < stringLength b then a else b;
  }
  # => "ab"  (shorter string preferred)
  ```
  */
  mostFrequent = list: options: let
    opts =
      if isAttrs options
      then options
      else {};
  in
    if list == []
    then null
    else let
      frequencies =
        foldl'
        (acc: item: let
          key = toString item;
          count = acc.${key}.count or 0;
          storedItem = acc.${key}.item or item;
        in
          acc
          // {
            ${key} = {
              item = storedItem;
              count = count + 1;
            };
          })
        {}
        list;

      itemsWithCounts = attrValues frequencies;

      maxCount =
        foldl'
        (max: entry:
          if entry.count > max
          then entry.count
          else max)
        0
        itemsWithCounts;

      tiedItems = map (entry: entry.item) (
        filter (entry: entry.count == maxCount) itemsWithCounts
      );
    in
      if opts ? compareItems
      then head (sort opts.compareItems tiedItems)
      else if opts ? tiebreaker
      then foldl' (cur: nxt: opts.tiebreaker cur nxt) (head tiedItems) (tail tiedItems)
      else head tiedItems;
in {
  inherit
    checkMembership
    countMatches
    has
    hasAll
    hasAllExact
    hasAtLeast
    hasAtLeastExact
    hasAtMost
    hasAtMostExact
    isIn
    isInExact
    isList
    mostFrequent
    ;

  _rootAliases = {
    inherit isList;
    checkListMembership = checkMembership;
    countListMatches = countMatches;
    hasAllInList = hasAll;
    hasAllExactInList = hasAllExact;
    hasAtLeastInList = hasAtLeast;
    hasAtLeastExactInList = hasAtLeastExact;
    hasAtMostInList = hasAtMost;
    hasAtMostExactInList = hasAtMostExact;
    isInList = isIn;
    isInExactList = isInExact;
  };

  _tests = runTests {
    checkMembership = {
      singleValueFound = mkTest {
        desired = true;
        command = ''checkMembership { value = "foo"; check = ["foo" "bar"]; }'';
        outcome = checkMembership {
          value = "foo";
          check = ["foo" "bar"];
        };
      };
      singleValueNotFound = mkTest {
        desired = false;
        command = ''checkMembership { value = "baz"; check = ["foo" "bar"]; }'';
        outcome = checkMembership {
          value = "baz";
          check = ["foo" "bar"];
        };
      };
      listWithOneMatch = mkTest {
        desired = true;
        command = ''checkMembership { value = ["foo" "qux"]; check = ["foo" "bar"]; }'';
        outcome = checkMembership {
          value = ["foo" "qux"];
          check = ["foo" "bar"];
        };
      };
      listWithNoMatches = mkTest {
        desired = false;
        command = ''checkMembership { value = ["qux" "quux"]; check = ["foo" "bar"]; }'';
        outcome = checkMembership {
          value = ["qux" "quux"];
          check = ["foo" "bar"];
        };
      };
      caseInsensitiveByDefault = mkTest {
        desired = true;
        command = ''checkMembership { value = "FOO"; check = ["foo" "bar"]; }'';
        outcome = checkMembership {
          value = "FOO";
          check = ["foo" "bar"];
        };
      };
      caseSensitiveWithExact = mkTest {
        desired = false;
        command = ''checkMembership { value = "FOO"; check = ["foo" "bar"]; exact = true; }'';
        outcome = checkMembership {
          value = "FOO";
          check = ["foo" "bar"];
          exact = true;
        };
      };
      emptyValueList = mkTest {
        desired = false;
        command = ''checkMembership { value = []; check = ["foo" "bar"]; }'';
        outcome = checkMembership {
          value = [];
          check = ["foo" "bar"];
        };
      };
      singleCheckValue = mkTest {
        desired = true;
        command = ''checkMembership { value = ["foo" "bar"]; check = "foo"; }'';
        outcome = checkMembership {
          value = ["foo" "bar"];
          check = "foo";
        };
      };
    };

    countMatches = {
      noMatches = mkTest {
        desired = 0;
        command = ''countMatches { value = ["qux" "quux"]; check = ["foo" "bar"]; }'';
        outcome = countMatches {
          value = ["qux" "quux"];
          check = ["foo" "bar"];
        };
      };
      oneMatch = mkTest {
        desired = 1;
        command = ''countMatches { value = ["foo" "qux"]; check = ["foo" "bar"]; }'';
        outcome = countMatches {
          value = ["foo" "qux"];
          check = ["foo" "bar"];
        };
      };
      allMatch = mkTest {
        desired = 2;
        command = ''countMatches { value = ["foo" "bar"]; check = ["foo" "bar" "baz"]; }'';
        outcome = countMatches {
          value = ["foo" "bar"];
          check = ["foo" "bar" "baz"];
        };
      };
      caseInsensitive = mkTest {
        desired = 2;
        command = ''countMatches { value = ["FOO" "Bar"]; check = ["foo" "bar"]; }'';
        outcome = countMatches {
          value = ["FOO" "Bar"];
          check = ["foo" "bar"];
        };
      };
      caseSensitive = mkTest {
        desired = 0;
        command = ''countMatches { value = ["FOO" "Bar"]; check = ["foo" "bar"]; exact = true; }'';
        outcome = countMatches {
          value = ["FOO" "Bar"];
          check = ["foo" "bar"];
          exact = true;
        };
      };
      duplicateValues = mkTest {
        desired = 2;
        command = ''countMatches { value = ["foo" "foo"]; check = ["foo" "bar"]; }'';
        outcome = countMatches {
          value = ["foo" "foo"];
          check = ["foo" "bar"];
        };
      };
    };

    isIn = {
      found = mkTest {
        desired = true;
        command = ''isIn "foo" ["foo" "bar"]'';
        outcome = isIn "foo" ["foo" "bar"];
      };
      notFound = mkTest {
        desired = false;
        command = ''isIn "qux" ["foo" "bar"]'';
        outcome = isIn "qux" ["foo" "bar"];
      };
      caseInsensitive = mkTest {
        desired = true;
        command = ''isIn "FOO" ["foo" "bar"]'';
        outcome = isIn "FOO" ["foo" "bar"];
      };
      listWithPartialMatch = mkTest {
        desired = true;
        command = ''isIn ["foo" "qux"] ["foo" "bar"]'';
        outcome = isIn ["foo" "qux"] ["foo" "bar"];
      };
      checkAgainstSingleValue = mkTest {
        desired = true;
        command = ''isIn "foo" "foo"'';
        outcome = isIn "foo" "foo";
      };
    };

    isInExact = {
      caseSensitiveMatch = mkTest {
        desired = true;
        command = ''isInExact "foo" ["foo" "bar"]'';
        outcome = isInExact "foo" ["foo" "bar"];
      };
      caseSensitiveNoMatch = mkTest {
        desired = false;
        command = ''isInExact "FOO" ["foo" "bar"]'';
        outcome = isInExact "FOO" ["foo" "bar"];
      };
      listWithCaseMismatch = mkTest {
        desired = true;
        command = ''isInExact ["FOO" "bar"] ["foo" "bar"]'';
        outcome = isInExact ["FOO" "bar"] ["foo" "bar"];
      };
    };

    hasAll = {
      allElementsFound = mkTest {
        desired = true;
        command = ''hasAll ["foo" "bar"] ["foo" "bar" "baz"]'';
        outcome = hasAll ["foo" "bar"] ["foo" "bar" "baz"];
      };
      notAllElementsFound = mkTest {
        desired = false;
        command = ''hasAll ["foo" "qux"] ["foo" "bar"]'';
        outcome = hasAll ["foo" "qux"] ["foo" "bar"];
      };
      caseInsensitive = mkTest {
        desired = true;
        command = ''hasAll ["FOO" "BAR"] ["foo" "bar"]'';
        outcome = hasAll ["FOO" "BAR"] ["foo" "bar"];
      };
      emptyList = mkTest {
        desired = true;
        command = ''hasAll [] ["foo" "bar"]'';
        outcome = hasAll [] ["foo" "bar"];
      };
    };

    hasAllExact = {
      allMatchWithCorrectCase = mkTest {
        desired = true;
        command = ''hasAllExact ["foo" "bar"] ["foo" "bar" "baz"]'';
        outcome = hasAllExact ["foo" "bar"] ["foo" "bar" "baz"];
      };
      caseMismatch = mkTest {
        desired = false;
        command = ''hasAllExact ["FOO" "bar"] ["foo" "bar"]'';
        outcome = hasAllExact ["FOO" "bar"] ["foo" "bar"];
      };
    };

    hasAtLeast = {
      exactlyTheCount = mkTest {
        desired = true;
        command = ''hasAtLeast ["foo" "bar"] ["foo" "bar" "baz"] 2'';
        outcome = hasAtLeast ["foo" "bar"] ["foo" "bar" "baz"] 2;
      };
      moreThanTheCount = mkTest {
        desired = true;
        command = ''hasAtLeast ["foo" "bar"] ["foo" "bar" "baz"] 1'';
        outcome = hasAtLeast ["foo" "bar"] ["foo" "bar" "baz"] 1;
      };
      lessThanTheCount = mkTest {
        desired = false;
        command = ''hasAtLeast ["foo" "qux"] ["foo" "bar"] 2'';
        outcome = hasAtLeast ["foo" "qux"] ["foo" "bar"] 2;
      };
      caseInsensitive = mkTest {
        desired = true;
        command = ''hasAtLeast ["FOO" "BAR"] ["foo" "bar"] 2'';
        outcome = hasAtLeast ["FOO" "BAR"] ["foo" "bar"] 2;
      };
    };

    hasAtLeastExact = {
      exactCaseMatch = mkTest {
        desired = true;
        command = ''hasAtLeastExact ["foo" "bar"] ["foo" "bar"] 2'';
        outcome = hasAtLeastExact ["foo" "bar"] ["foo" "bar"] 2;
      };
      caseMismatch = mkTest {
        desired = false;
        command = ''hasAtLeastExact ["FOO" "bar"] ["foo" "bar"] 2'';
        outcome = hasAtLeastExact ["FOO" "bar"] ["foo" "bar"] 2;
      };
    };

    hasAtMost = {
      exactlyTheCount = mkTest {
        desired = true;
        command = ''hasAtMost ["foo" "bar"] ["foo" "baz"] 1'';
        outcome = hasAtMost ["foo" "bar"] ["foo" "baz"] 1;
      };
      lessThanTheCount = mkTest {
        desired = true;
        command = ''hasAtMost ["foo"] ["foo" "bar"] 2'';
        outcome = hasAtMost ["foo"] ["foo" "bar"] 2;
      };
      moreThanTheCount = mkTest {
        desired = false;
        command = ''hasAtMost ["foo" "bar"] ["foo" "bar" "baz"] 1'';
        outcome = hasAtMost ["foo" "bar"] ["foo" "bar" "baz"] 1;
      };
      noMatchesReturnsFalse = mkTest {
        desired = false;
        command = ''hasAtMost ["qux" "quux"] ["foo" "bar"] 5'';
        outcome = hasAtMost ["qux" "quux"] ["foo" "bar"] 5;
      };
      caseInsensitive = mkTest {
        desired = true;
        command = ''hasAtMost ["FOO"] ["foo" "bar"] 1'';
        outcome = hasAtMost ["FOO"] ["foo" "bar"] 1;
      };
    };

    hasAtMostExact = {
      caseSensitiveMatch = mkTest {
        desired = true;
        command = ''hasAtMostExact ["foo"] ["foo" "bar"] 1'';
        outcome = hasAtMostExact ["foo"] ["foo" "bar"] 1;
      };
      caseSensitiveNoMatch = mkTest {
        desired = false;
        command = ''hasAtMostExact ["FOO"] ["foo" "bar"] 1'';
        outcome = hasAtMostExact ["FOO"] ["foo" "bar"] 1;
      };
    };

    mostFrequent = {
      singleWinner = mkTest {
        desired = "b";
        command = ''mostFrequent ["a" "b" "b"] {}'';
        outcome = mostFrequent ["a" "b" "b"] {};
      };
      emptyListReturnsNull = mkTest' null (mostFrequent [] {});
      singleElement = mkTest {
        desired = "a";
        command = ''mostFrequent ["a"] {}'';
        outcome = mostFrequent ["a"] {};
      };
      tieBrokenByCompareItems = mkTest {
        desired = "a";
        command = ''mostFrequent ["a" "b" "b" "a"] { compareItems = a: b: if a < b then -1 else if a > b then 1 else 0; }'';
        outcome = mostFrequent ["a" "b" "b" "a"] {
          compareItems = a: b:
            if a < b
            then -1
            else if a > b
            then 1
            else 0;
        };
      };
      tieBrokenByTiebreaker = mkTest {
        desired = "ab";
        command = ''mostFrequent ["abc" "ab" "abc" "ab"] { tiebreaker = a: b: if stringLength a < stringLength b then a else b; }'';
        outcome = mostFrequent ["abc" "ab" "abc" "ab"] {
          tiebreaker = a: b:
            if stringLength a < stringLength b
            then a
            else b;
        };
      };
      allSameFrequency = mkTest {
        desired = true;
        command = ''builtins.isString (mostFrequent ["x" "y" "z"] {})'';
        outcome = builtins.isString (mostFrequent ["x" "y" "z"] {});
      };
    };
  };
}

{__, ...}: let
  __exports = {
    internal =
      {}
      // attrsets
      // lists
      // debug
      // filesystem
      // strings
      // trivial
      // {};
    external = trivial;
  };

  attrsets = with __.attrsets.predicates; {
    isAllEnabledAttrs = allEnabled;
    isAnyEnabledAttrs = anyEnabled;
    isTypedAttrs = isTyped;
    isWaylandEnabledAttrs = waylandEnabled;
  };

  lists = with __.lists.predicates; {
    inherit isEnum;
  };

  debug = with __.debug.predicates; {
    inherit isTest;
  };

  filesystem = with __.filesystem.predicates; {
    isPathLike = isLike;
    isPath' = isPath;
    isStorePath' = isStorePath;
    inherit
      isExcludedFile
      isFlakePath
      isInExcludedFolder
      isNixFile
      pathExists
      isPathlike
      ;
  };

  strings = with __.strings.predicates; {
    isBinaryString = isBinary;
    isStringLike = isLike;
    isStringConvertible = isConvertible;
    isPOSIXString = isPOSIX;
  };

  trivial = {
    inherit isBool isFloat isFunction isInt typeOf;
    inherit (__.content.emptiness) isEmpty isNotEmpty;
  };

  /**
  Return the Nix type of a value as a string.

  Delegates to `builtins.typeOf`.

  # Type
  ```nix
  typeOf :: any -> string
  ```

  # Examples
  ```nix
  typeOf "hello"      # => "string"
  typeOf 42           # => "int"
  typeOf true         # => "bool"
  typeOf []           # => "list"
  typeOf { a = 1; }  # => "set"
  typeOf null         # => "null"
  ```
  */
  inherit (builtins) typeOf;

  /**
  Check whether a value is a boolean.

  # Type
  ```nix
  isBool :: any -> bool
  ```

  # Examples
  ```nix
  isBool true   # => true
  isBool false  # => true
  isBool 1      # => false
  ```
  */
  inherit (builtins) isBool;

  /**
  Check whether a value is a floating point number.

  # Type
  ```nix
  isFloat :: any -> bool
  ```

  # Examples
  ```nix
  isFloat 1.5  # => true
  isFloat 1    # => false
  ```
  */
  isFloat = input: builtins.typeOf input == "float";

  /**
  Check whether a value is a function.

  # Type
  ```nix
  isFunction :: any -> bool
  ```

  # Examples
  ```nix
  isFunction (x: x)   # => true
  isFunction "hello"  # => false
  ```
  */
  inherit (builtins) isFunction;

  /**
  Check whether a value is an integer.

  # Type
  ```nix
  isInt :: any -> bool
  ```

  # Examples
  ```nix
  isInt 1    # => true
  isInt 1.0  # => false
  isInt "1"  # => false
  ```
  */
  isInt = input: builtins.typeOf input == "int";
in
  __exports.internal // {__rootAliases = __exports.external;}

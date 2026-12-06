{__, ...}: let
  meta = let
    doc = ''
      Derived Value Option Type

      Defines a custom NixOS option type for module outputs that recursively
      merges attribute sets and concatenates lists.

      This type is useful for options that accumulate configuration from
      multiple modules, such as package lists, service configurations, or
      any nested attribute set where later modules should extend rather than
      override earlier ones.

      ## Behavior

      - Plain attribute sets (not derivations, not special types) are merged
        recursively using this same type.
      - Lists are concatenated.
      - All other values use standard NixOS option merging (last value wins).

      ## Exports

      - `derivedValueType`: The base option type for recursive merge + concat.
      - `derivedValueAttrs`: Shorthand for `attrsOf derivedValueType`.
      - `attrsOfDerivedValue`: Alias for `derivedValueAttrs`.
    '';
    functions = {
      inherit derivedValueType derivedValueAttrs;
      attrsOfDerivedValue = derivedValueAttrs;
    };
    exports = {
      local = functions;
      store = functions;
    };
  in {inherit doc exports functions;};
  inherit (__.attrsets.predicates) isDerivation;
  inherit (__.lists.predicates) all;
  inherit (__.options.construction) mkOptionType;
  inherit (__.types.combinators) attrsOf listOf;
  inherit (__.types.predicates) isAttrs isList;
  inherit (__.types.primitives) anything;

  derivedValueType = mkOptionType {
    name = "derived module output";
    description = "recursively merged module output with concatenated lists";
    check = _value: true;
    merge = location: definitions: let
      values = map (definition: definition.value) definitions;
      isPlainAttrs = value:
        isAttrs value
        && !(isDerivation value)
        && !(value ? _type)
        && !(value ? outPath)
        && !(value ? __toString);
    in
      if all isPlainAttrs values
      then (attrsOf derivedValueType).merge location definitions
      else if all isList values
      then (listOf anything).merge location definitions
      else anything.merge location definitions;
  };

  derivedValueAttrs = attrsOf derivedValueType;
in
  meta.exports.local
  // {
    __docs = meta.doc;
    __rootAliases = meta.exports.store;
  }

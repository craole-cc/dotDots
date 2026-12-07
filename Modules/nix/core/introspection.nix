{
  config,
  __,
  options,
  top,
  ...
}: let
  inherit (__.attrsets.access) foldlAttrs;
  inherit (__.attrsets.transformation) mapAttrs removeAttrs;
  inherit (__.lists.construction) concatLists;
  inherit (__.lists.access) last;
  inherit (__.lists.aggregation) foldl';
  inherit (__.lists.predicates) all;
  inherit (__.options.construction) mkOption mkOptionType;
  inherit (__.types.primitives) anything;
  inherit (__.types.predicates) isAttrs isDerivation isList isOption;

  mergeOutput = values:
    if all isAttrs values
    then
      foldl' (
        merged: value:
          foldlAttrs (
            result: name: item:
              result
              // {
                ${name} =
                  if result ? ${name}
                  then
                    mergeOutput [
                      result.${name}
                      item
                    ]
                  else item;
              }
          )
          merged
          value
      ) {}
      values
    else if all isList values
    then concatLists values
    else last values;

  outputType = mkOptionType {
    name = "staged output";
    description = "recursively merged staged output";
    check = _: true;
    merge = _: definitions: mergeOutput (map (definition: definition.value) definitions);
  };

  resolvedOptions = options.${top}.resolved or {};

  optionDefaults = node:
    if isOption node
    then node.default or null
    else mapAttrs (_: optionDefaults) node;

  diff = defaults: values:
    if isDerivation defaults || isDerivation values
    then
      if isDerivation defaults && isDerivation values && defaults.drvPath == values.drvPath
      then {}
      else values
    else if isAttrs values && isAttrs defaults
    then
      foldlAttrs (
        result: name: value:
          if defaults ? ${name}
          then let
            difference = diff defaults.${name} value;
          in
            if difference == {}
            then result
            else result // {${name} = difference;}
          else result // {${name} = value;}
      ) {}
      values
    else if values == defaults
    then {}
    else values;

  defaults = optionDefaults resolvedOptions;
in {
  options.${top} = {
    defaults = mkOption {
      description = "Schema-derived default dotDots input values";
      default = {};
      type = anything;
    };
    updates = mkOption {
      description = "Sparse dotDots input values differing from defaults";
      default = {};
      type = anything;
    };
    outputs = mkOption {
      description = "Sparse effective NixOS configuration outputs";
      default = {};
      type = outputType;
    };
  };

  config.${top} = {
    inherit defaults;
    updates = diff defaults config.${top}.resolved;
    outputs = {
      home-manager.users = mapAttrs (_: user: removeAttrs user [top]) config.home-manager.users;
    };
  };
}

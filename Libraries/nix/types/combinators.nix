{__, ...}: let
  __exports = {
    internal = {inherit (__.modules.types) derivedValueType derivedValueAttrs;};
    external = {};
  };
in
  __exports.internal // {__rootAliases = __exports.external;}

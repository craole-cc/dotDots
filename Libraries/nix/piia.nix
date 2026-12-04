{ lib, ... }:
let
  inherit (lib.attrsets) recursiveUpdate;
  inherit (lib.lists) foldl';
in
  {
    piia = {
      packages = {
        resolution = {
          ofPiInput = inputs: let
            piInput = inputs.piia or inputs.pi;
            if piInput == null then null else piInput;
          in piInput;
        };
      };
      modules = {
        evaluation = {
          inherit (lib.modules.evaluation) evalModules;
        };
        construction = {
          inherit (lib.modules.construction) mkIf mkMerge mkOverride;
        };
      };
      attrsets = {
        aggregation = {inherit (lib.attrsets) recursiveUpdate;};
        construction = {inherit (lib.attrsets) optionalAttrs listToAttrs;};
      };
      options = {
        construction = {inherit (lib.options) mkOption;};
      };
    };
  }
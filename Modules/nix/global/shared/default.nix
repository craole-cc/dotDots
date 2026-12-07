args: let
  inherit (args.__.attrsets.aggregation) mergeSafe;
  lib = import ./lib args;
  formatting = import ./fmt (args // lib);
  checks = import ./checks (args // lib);
in
  mergeSafe [lib formatting checks]

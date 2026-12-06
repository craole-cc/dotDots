{
  lix,
  pkgs,
  system,
  configurations ? {},
  ...
}: let
  inherit (lix.attrsets.construction) listToAttrs;
  inherit (lix.attrsets.access) attrNames;
  inherit (lix.attrsets.transformation) filterAttrs;
  inherit (lix.strings.transformation) unsafeDiscardStringContext;

  systems = configurations.nixosConfigurations or {};
  hosts = filterAttrs (_: sys: sys.hostSystem == system) systems;

  mk = name: {
    name = "core-export-${name}";
    value = let
      drv = hosts.${name}.config.system.build.toplevel.drvPath;
    in
      pkgs.runCommand "core-export-${name}" {} ''
        echo ${unsafeDiscardStringContext drv} > $out
      '';
  };
in {checks = listToAttrs (map mk (attrNames hosts));}

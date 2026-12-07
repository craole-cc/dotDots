{
  __,
  pkgs,
  system,
  configurations ? {},
  ...
}: let
  inherit (__.attrsets.construction) listToAttrs;
  inherit (__.attrsets.access) attrNames;
  inherit (__.attrsets.transformation) filterAttrs;
  inherit (__.strings.transformation) unsafeDiscardStringContext;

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

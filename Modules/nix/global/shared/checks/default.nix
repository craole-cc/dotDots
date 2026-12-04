{
  lix,
  pkgs,
  system,
  schema,
  mkCoreConfiguration,
  ...
}: let
  inherit (lix.attrsets.construction) listToAttrs;
  inherit (lix.attrsets.access) attrNames;
  inherit (lix.attrsets.transformation) filterAttrs;
  inherit (lix.strings.transformation) unsafeDiscardStringContext;

  hosts = filterAttrs (_: host: host.system == system) schema.hosts;

  mk = name: {
    name = "core-export-${name}";
    value = let
      drv = (mkCoreConfiguration {host = hosts.${name};}).config.system.build.toplevel.drvPath;
    in
      pkgs.runCommand "core-export-${name}" {} ''
        echo ${unsafeDiscardStringContext drv} > $out
      '';
  };
in {checks = listToAttrs (map mk (attrNames hosts));}

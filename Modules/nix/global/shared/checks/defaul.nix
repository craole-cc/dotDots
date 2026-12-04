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

  hosts = filterAttrs (_: host: host.system == system) schema.hosts;

  mk = name: {
    name = "core-export-${name}";
    value = let
      drv = (mkCoreConfiguration {host = hosts.${name};}).config.system.build.toplevel.drvPath;
    in
      pkgs.runCommand "core-export-${name}" {} ''
        echo ${builtins.unsafeDiscardStringContext drv} > $out
      '';
  };
in {
  checks = listToAttrs (map mk (attrNames hosts));
}

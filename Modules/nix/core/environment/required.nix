{
  host,
  inputs,
  __,
  pkgs,
  ...
}: let
  inherit (__.applications.registry) resolve;
  inherit (__.applications.runtime) resolvePackage;
  inherit (__.attrsets.access) attrByPath;
  inherit (__.debug.tracing) tryEval;
  inherit (__.lists.transformation) unique;
  inherit (__.schema.applications) mkApplications;
  inherit (__.strings.construction) splitString;
  inherit (pkgs.stdenv.hostPlatform) system;

  required = (mkApplications {inherit host;}).requiredPackages;
  packageFor = name: let
    registered = tryEval (resolve {value = name;});
    package =
      if registered.success && (registered.value.package.attribute or null) != null
      then
        resolvePackage {
          inherit inputs pkgs system;
          app = registered.value;
        }
      else attrByPath (splitString "." name) null pkgs;
  in
    if package == null
    then throw "Host '${host.name}' requires package '${name}', but it could not be resolved."
    else package;
in {
  environment.systemPackages = unique (map packageFor required);
}

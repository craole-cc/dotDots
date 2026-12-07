{
  host,
  # lib,
  __,
  pkgs,
  user,
  ...
}: let
  inherit (__.attrsets.resolution) package;
  inherit (__.filesystem.traversal) importAll;
in {
  home = {
    inherit (host) stateVersion;
    packages = map (
      shell:
        package {
          inherit pkgs;
          target = shell;
        }
    ) (user.shells or []);
  };

  imports = (importAll ./.).value;
}

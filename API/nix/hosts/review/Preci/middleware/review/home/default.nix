{
  data,
  __,
  ...
}: let
  inherit (__.attrsets) listToAttrs attrValues;
  inherit (__.lists) unique;

  home = listToAttrs (map (user: {
    inherit (user) name;
    value = {
      packages = unique (
        user.infrastructure.packages.packages
        ++ (user.infrastructure.capabilities.home.packages or [])
      );
    };
  }) (attrValues data.principals));
in
  home

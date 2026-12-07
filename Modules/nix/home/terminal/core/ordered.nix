{
  apps,
  config,
  __,
  pkgs,
  user,
  ...
}: let
  inherit (__.applications.generators) userApplicationConfig;
  inherit (__.lists.aggregation) concatMap;
  inherit (__.lists.predicates) elem;
  inherit (__.lists.selection) filter;
  # These modules configure and install their own packages. Other selected
  # terminals still need to be installed, regardless of their list position.
  dedicated = ["ghostty" "foot" "kitty" "warp-terminal"];
  additional = filter (entry: !(elem entry.name dedicated)) apps.terminal;
in {
  home.packages =
    concatMap (
      entry:
        (userApplicationConfig {
          inherit config pkgs user;
          inherit (entry) name;
          kind = "terminal";
        }).home.packages
    )
    additional;
}

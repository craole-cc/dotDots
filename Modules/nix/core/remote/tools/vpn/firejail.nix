{
  config,
  __,
  pkgs,
  ...
}: let
  inherit (__.attrsets.construction) listToAttrs;
  inherit (__.modules.construction) mkContext mkConfig;
  inherit (__.sources.access) getExe;

  context = mkContext {
    inherit config;
    dom = "remote";
    sub = "tools";
    mod = "vpn-firejail";
  };

  vpnRoot = context.resolved.remote.tools;
  apps = vpnRoot.vpn-openvpn.defined.apps or [];

  mkWrapped = app: {
    name = app;
    value = {
      executable = getExe pkgs.${app};
      extraArgs = ["--netns=vpn"];
    };
  };
in
  mkConfig {
    inherit context;
    predicate = apps != [];
    options = {};
    outputs.programs.firejail = {
      enable = true;
      wrappedBinaries = listToAttrs (map mkWrapped apps);
    };
  }

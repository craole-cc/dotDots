{
  config,
  host,
  __,
  ...
}: let
  inherit (__.lists.predicates) isIn;
  inherit (__.modules.construction) mkConfig mkContext mkForce;
  inherit (__.options.construction) mkEnable;
  inherit (__.attrsets.transformation) mapAttrs;

  context = mkContext {
    inherit config;
    dom = "virtualization";
    mod = "podman";
  };
  inherit (context) cfg;

  interactiveUsers =
    __.attrsets.transformation.filterAttrs
    (_: user: (user.role or "") != "service")
    (host.users.data.enabled or {});
in
  mkConfig {
    inherit context;
    options.enable = mkEnable {
      inherit context;
      condition =
        isIn "podman" (host.packages.extra or [])
        || isIn "podman-compose" (host.packages.extra or []);
    };
    outputs = {
      virtualisation.podman = {
        inherit (cfg) enable;
        dockerCompat = cfg.enable;
      };

      # Keep Podman's Docker-compatible CLI without installing either API socket.
      systemd.sockets.podman.wantedBy = mkForce [];
      systemd.user.sockets.podman.wantedBy = mkForce [];

      users.users = mapAttrs (_: _: {autoSubUidGidRange = true;}) interactiveUsers;
    };
  }

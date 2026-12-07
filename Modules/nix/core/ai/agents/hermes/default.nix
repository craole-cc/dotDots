{
  config,
  host,
  __,
  ...
}: let
  dom = "ai";
  sub = "agents";
  mod = "hermes-agent";

  inherit (__.lists.predicates) isIn;
  inherit (__.schema.packages) selectedPackages;
  inherit (__.modules.construction) mkConfig mkContext;
  inherit (__.options.construction) mkEnable;

  context = mkContext {inherit config dom sub mod;};
in
  mkConfig {
    inherit context;

    # This records whether the host's primary user selected Hermes.  Hermes is
    # still configured and run by its Home Manager module, so this core module
    # deliberately does not reference services.hermes-agent.
    options = {
      enable = mkEnable {
        inherit context;
        condition =
          isIn ["hermes" "hermes-agent" "hermes-desktop"]
          (selectedPackages (host.users.data.primary or {}));
      };
    };

    outputs = {};
  }

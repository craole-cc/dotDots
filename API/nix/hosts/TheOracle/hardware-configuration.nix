{
  system = "aarch64-linux";

  specs = {
    machine = "cloud"; # OCI free-tier ARM instance

    cpu = {
      arch = "aarch64";
      brand = "ampere";
      cores = 2;
    };
  };

  devices = {
    network = ["enp0s6"];

    # No storage devices.boot/file/swap: Nix doesn't manage this host's
    # filesystem or bootloader, that's owned by Ubuntu/cloud-init.
  };
}

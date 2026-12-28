(import ./hardware-configuration.nix)
// {
  stateVersion = "25.05";
  class = "home-manager";
  id = "9ab9ae6f";

  paths = {
    roots.repo = "/home/craole/Projects/craole-cc/dotDots";
  };

  # This Home Manager host already provides a working Docker daemon. Keep the
  # Hindsight service containerized so its pg0/PostgreSQL runtime dependencies
  # remain inside the image instead of leaking host shared-library requirements
  # into the native Nix shell.
  shells.ai.hindsight.runtime = "docker";

  interface.headless = true;

  locale = {
    timeZone = "America/Jamaica";
    defaultLocale = "en_US.UTF-8";
  };

  functionalities = [
    "control-plane"
    "network"
    "storage"
    "virtualization"
    "vpn"
    "wired"
  ];

  access = {
    # ssh = ""; # add if you want a recorded pubkey, e.g. for provisioning notes

    remote = {
      ssh = {
        enable = true;
        keyOnly = true;
      };
      tailscale.enable = true;
    };
  };

  network.backend = "systemd-networkd"; # or "networkd"/native ubuntu netplan; adjust if you know otherwise

  principals = [
    {
      name = "craole";
      profile = "server";
      enable = true;
      autoLogin = false;
      role = "administrator";
    }
  ];
}

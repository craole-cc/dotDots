{host, ...}: {
  services.kdeconnect = {
    enable = !(host.interface.headless or false);
    indicator = !(host.interface.headless or false);
  };
}

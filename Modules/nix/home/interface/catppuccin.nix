{host, lib, style, ...}: let
  enable = style.catppuccin;
  inherit (style) flavor accent;
in {
  catppuccin = {
    inherit accent enable flavor;
    autoEnable = enable;
    cache = {inherit enable;};
    helix.enable = false;
    foliate.enable = lib.mkIf (host.interface.headless or false) false;
  };
}

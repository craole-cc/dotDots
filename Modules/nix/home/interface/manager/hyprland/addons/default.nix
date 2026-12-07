{
  dmsEnabled ? false,
  config,
  __,
  mkIf,
  mkMerge,
  ...
}: {
  programs = mkMerge [
    (import ./lock.nix {inherit config __;})
    # (import ./panel.nix)
    (import ./shot.nix)
  ];

  services = mkMerge [
    (mkIf (!dmsEnabled) (import ./idle.nix))
    (import ./paper.nix {})
    (mkIf (!dmsEnabled) (import ./polkit.nix))
    # // (import ./shell.nix)
    (import ./sunset.nix)
    # {
    #   mako.enable = true;
    # }
  ];
}

{
  imports = [
    ./avatar.nix
    ./project-navigation.nix
    # ./programs
    # ./services
  ];

  home.sessionPath = ["$HOME/.cargo/bin"];
}

{
  services.lorri.enable = true;

  programs.bash.initExtra = ''
    # Some SSH sessions start the user manager without exporting its runtime path.
    if [[ -n "$SSH_CONNECTION" && -z "$XDG_RUNTIME_DIR" && -O "/run/user/$UID" ]]; then
      export XDG_RUNTIME_DIR="/run/user/$UID"
    fi
  '';
}

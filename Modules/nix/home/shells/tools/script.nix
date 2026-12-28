{pkgs, user, __, ...}: {
  home.packages = with pkgs; [
    gcc
    rust-script
    shellcheck
    shfmt
    nixfmt
    alejandra
    nil
    nixd
  ] ++ __.lists.construction.optionals (__.lists.predicates.elem "powershell" (user.packages.shell or [])) [
    pkgs.powershell
    pkgs.powershell-editor-services
  ];
}

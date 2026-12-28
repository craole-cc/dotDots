{
  config,
  host,
  __,
  pkgs,
  ...
}: let
  inherit (__.sources.access) getExe';
  inherit (__.strings.transformation) escapeShellArg;
  avatar = "${config.home.homeDirectory}/.face";
  dms = getExe' config.programs.dank-material-shell.package "dms";
  setProfile = pkgs.writeShellScript "set-dms-profile" ''
    for attempt in $(${pkgs.coreutils}/bin/seq 1 5); do
      # DMS can return "Target not found." with exit status zero during startup.
      if response="$(${pkgs.coreutils}/bin/timeout 2 ${dms} ipc call profile setImage ${escapeShellArg avatar})"; then
        case "$response" in
          "SUCCESS: Profile image set to "*)
            if current="$(${pkgs.coreutils}/bin/timeout 2 ${dms} ipc call profile getImage)" && [ "$current" = ${escapeShellArg avatar} ]; then
              exit 0
            fi
            ;;
        esac
      fi
      ${pkgs.coreutils}/bin/sleep 1
    done
    echo "DMS is not ready; leaving the profile image unchanged" >&2
    exit 0
  '';
in {
  home.file.".face".source = ./avatar.jpg;
  systemd.user.services.dms-profile = __.modules.construction.mkIf (!(host.interface.headless or false)) {
    Unit = {
      Description = "Set the DMS profile image";
      After = ["dms.service"];
      PartOf = ["dms.service"];
    };
    Service = {
      Type = "oneshot";
      RemainAfterExit = true;
      TimeoutStartSec = "30s";
      ExecStart = setProfile;
    };
    Install.WantedBy = ["dms.service"];
  };
}

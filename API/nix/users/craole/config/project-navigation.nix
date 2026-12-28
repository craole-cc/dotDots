{lib, ...}: let
  projectRoot = lib.concatStringsSep "/" (import ../../../paths).stems.home.projects;
  projectAliases = {
    cdcc = "craole-cc";
    cdliq = "lignum-iq";
    cdsot = "source-of-truth";
    cdstiq = "stIQwidi";
    cdtword = "that_word";
  };
in {
  programs.bash = {
    shellAliases =
      (builtins.mapAttrs (_name: project: "dotdots_cd_project ${lib.escapeShellArg project}") projectAliases)
      // {cdccc = ''cd -- "$HOME/${projectRoot}/craole-cc/craole-cc"'';};
    initExtra = ''
      dotdots_cd_project() {
        local project="$1"
        local root="$HOME/${projectRoot}"
        if [[ -d "$root/Craole/$project" ]]; then
          cd -- "$root/Craole/$project"
        else
          cd -- "$root/craole-cc/$project"
        fi
      }
    '';
  };
}

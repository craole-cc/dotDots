{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = inputs @ {...}:
    inputs.flake-utils.lib.eachDefaultSystem (
      system: let
        src = import ./. {inherit inputs system;};
        inherit (src) name lib paths pkgs description;
        inherit (lib.attrsets) attrValues listToAttrs;
        inherit (lib.lists) concatMap;

        e = src.env;

        #> Build-time script substitution — @cmd@ and var name placeholders
        mkScript = {
          scriptPath,
          cmd,
          extraSubstitutions ? {},
        }:
          pkgs.substituteAll ({
              src = scriptPath;
              inherit cmd;
              isExecutable = true;
            }
            // extraSubstitutions);

        scripts = pkgs.symlinkJoin {
          name = "${name}-scripts";
          paths = [
            (pkgs.writeShellScriptBin "mpv" (builtins.readFile (mkScript {
              scriptPath = paths.bin.mpv.store;
              cmd = "${pkgs.mpv}/bin/mpv";
              extraSubstitutions = {cfgVar = e.mpv.cfg.var;};
            })))
            (pkgs.writeShellScriptBin "mpd" (builtins.readFile (mkScript {
              scriptPath = paths.bin.mpd.store;
              cmd = "${pkgs.mpd}/bin/mpd";
              extraSubstitutions = {
                cfgVar = e.mpd.cfg.var;
                musicVar = e.music.var;
              };
            })))
            (pkgs.writeShellScriptBin "ytd" (builtins.readFile (mkScript {
              scriptPath = paths.bin.ytd.store;
              cmd = "${pkgs.yt-dlp}/bin/yt-dlp";
              extraSubstitutions = {
                cfgVar = e.ytd.cfg.var;
                downloadsVar = e.downloads.var;
              };
            })))
          ];
        };

        #> Substitute @ytdlp@ in mpv settings.conf at build time
        mpvSettings = pkgs.substituteAll {
          src = paths.cfg.mpv.store + "/settings.conf";
          ytdlp = pkgs.yt-dlp;
        };

        #> Flatten nested { var, val } leaves -> { VAR = "val"; } for mkShell
        isLeaf = v: v ? var && v ? val;
        collectLeaves = v:
          if isLeaf v
          then [v]
          else concatMap collectLeaves (attrValues v);

        shellEnv = listToAttrs (
          map ({
            var,
            val,
          }: {
            name = var;
            value = toString val;
          })
          (collectLeaves src.env)
        );
      in {
        devShells.default = pkgs.mkShell {
          env = shellEnv;

          packages =
            [scripts]
            ++ (with pkgs; [
              feh
              imv
              swww
              ncmpcpp
              mpc-cli
              mpd
              curseradio
              playerctl
              pamixer
              shortwave
              strawberry
              btop
              ffmpeg
              curl
              fzf
              jq
              libnotify
              mediainfo
              rlwrap
              socat
              xclip
              freetube
              mpvc
              yt-dlp
              bash
            ]);

          shellHook = ''
            #> Create runtime cfg dirs (writable, under $HOME)
            mkdir -p \
              "${e.mpv.cfg.val}" \
              "${e.mpd.cfg.val}" \
              "${e.ytd.cfg.val}" \
              "${e.music.val}"   \
              "${e.videos.val}"  \
              "${e.pictures.val}"\
              "${e.downloads.val}"

            #> Copy config templates only if not already customized
            [[ -f "${e.mpv.cfg.val}/mpv.conf"      ]] || cp ${mpvSettings}                         "${e.mpv.cfg.val}/mpv.conf"
            [[ -f "${e.mpv.cfg.val}/input.conf"     ]] || cp ${paths.cfg.mpv.store}/input.conf      "${e.mpv.cfg.val}/input.conf"
            [[ -f "${e.mpd.cfg.val}/mpd.conf"       ]] || cp ${paths.cfg.mpd.store}/settings.conf   "${e.mpd.cfg.val}/mpd.conf"
            [[ -f "${e.ytd.cfg.val}/yt-dlp.conf"    ]] || cp ${paths.cfg.ytd.store}/settings.conf   "${e.ytd.cfg.val}/yt-dlp.conf"

            printf "%s\n\n" "${description}"
            printf "Video Tools:\n"
            printf "  mpv  - Enhanced MPV with custom config\n"
            printf "  ytd  - Download videos (usage: ytd <url> [quality])\n\n"
            printf "Image Viewers:\n"
            printf "  feh  - Light image viewer\n"
            printf "  imv  - Alternative image viewer\n\n"
            printf "Music & Radio:\n"
            printf "  ncmpcpp     - Music player (dir: %s)\n" "${e.music.val}"
            printf "  mpd         - Music daemon\n"
            printf "  curseradio  - Terminal radio\n\n"
          '';
        };
      }
    );
}

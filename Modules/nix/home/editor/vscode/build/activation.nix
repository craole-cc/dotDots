{
  entryAfter,
  dms,
  __,
  app,
  profile,
  pkgs,
  ...
}: let
  inherit (__.attrsets.access) attrNames;
  inherit (__.attrsets.construction) optionalAttrs;
  inherit (__.attrsets.transformation) filterAttrs;
  inherit (__.strings.transformation) escapeShellArg;
  inherit (__.strings.construction) concatStringsSep;
  inherit (__.filesystem.primitives) concat;

  declaredExtensions = concatStringsSep " " (map escapeShellArg (attrNames app.files.extension));
  materialIconTheme = "${app.directories.extension}/PKief.material-icon-theme";

  extensions = let
    mk = stem:
      concat {
        inherit stem;
        root = app.directories.extension;
      };
  in {
    # Declarative manifest of the profile. Recent VS Code builds do not read
    # this file, so cache invalidation belongs to the prune hook below.
    "${mk ".extensions-immutable.json"}" = {
      text = pkgs.vscode-utils.toExtensionJson profile.extensions;
    };
  };

  activation = let
    mk = stem:
      concat {
        inherit stem;
        root = app.directories.configuration;
      };
    for = type: escapeShellArg app.files.${type};
  in
    {
      # Everything in the extension directory is owned by this profile. Editor
      # state (extension cache, update bookkeeping) is removed as well: an
      # auto-updated `<id>-<version>` directory left behind in extensions.json
      # is what surfaces as "Unable to read file '<id>-<version>/package.json'".
      pruneUndeclaredVSCodeExtensions = entryAfter ["linkGeneration"] ''
        extension_dir=${escapeShellArg app.directories.extension}
        for installed in "$extension_dir"/* "$extension_dir"/.??*; do
          [ -e "$installed" ] || [ -L "$installed" ] || continue
          case ''${installed##*/} in
            # Volatile paths owned by the editor or by the DMS theme seed.
            .extensions-immutable.json|danklinux.dms-theme-*) continue ;;
          esac
          declared=0
          for expected in ${declaredExtensions}; do
            if [ "$installed" = "$expected" ]; then
              declared=1
              break
            fi
          done
          [ "$declared" = 1 ] || ${__.toolkit.binaries.rmrf} "$installed"
        done
      '';

      # VS Code writes settings/keybindings itself. Materialise the
      # declarative profile as regular files on activation instead of
      # linking them into the Nix store, so runtime saves do not fail
      # EROFS. A future activation restores the declared baseline.
      materialiseVSCodeProfile = entryAfter ["linkGeneration"] ''
        materialise_json() {
          source="$1"
          target="$2"

          ${__.toolkit.binaries.mkdirp} "$(${__.toolkit.binaries.dirname} "$target")"
          ${__.toolkit.binaries.rmf} "$target"
          ${__.toolkit.binaries.install0644} "$source" "$target"
        }

        materialise_json ${for "settings"} "${mk "settings.json"}"
        materialise_json ${for "keybindings"} "${mk "keybindings.json"}"
      '';
    }
    // optionalAttrs (app.files.extension ? ${materialIconTheme}) {
      # Material Icon Theme generates its manifest and custom SVG clones in its
      # installation directory. Preserve those writes until the package changes.
      materialiseVSCodeIconTheme = entryAfter ["linkGeneration" "pruneUndeclaredVSCodeExtensions"] ''
        source=${escapeShellArg app.files.extension.${materialIconTheme}.source}
        target=${escapeShellArg materialIconTheme}
        marker="$target/.dotdots-source"

        if [ -L "$target" ] || [ ! -f "$marker" ] ||
          [ "$(${__.toolkit.binaries.cat} "$marker" 2>/dev/null)" != "$source" ]; then
          ${__.toolkit.binaries.mkdirp} ${escapeShellArg app.directories.extension}
          temporary="$(${__.toolkit.binaries.mktempd} ${escapeShellArg "${app.directories.extension}/.material-icons.XXXXXX"})"
          ${__.toolkit.binaries.cp} -RL "$source/." "$temporary/"
          ${__.toolkit.binaries.chmodRuw} "$temporary"
          printf '%s\n' "$source" > "$temporary/.dotdots-source"
          ${__.toolkit.binaries.rmrf} "$target"
          ${__.toolkit.binaries.mvf} "$temporary" "$target"
        fi
      '';
    };
in {
  file = filterAttrs (target: _: target != materialIconTheme) app.files.extension // extensions;
  activation = activation // dms;
}

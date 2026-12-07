{
  config,
  cfg,
  json,
  __,
  profile,
  ...
}: let
  inherit (__.attrsets.access) attrNames;
  inherit (__.attrsets.construction) listToAttrs;
  inherit (__.filesystem.access) readDir;
  inherit (__.filesystem.primitives) concat;
  inherit (__.lists.aggregation) concatMap;

  mkExtension = extension:
    if extension ? vscodeExtUniqueId
    then [extension.vscodeExtUniqueId]
    else
      attrNames (readDir (concat {
        root = extension;
        stem = ["share" "vscode" "extensions"];
      }));

  mkHome = stem:
    concat {
      inherit stem;
      root = config.home.homeDirectory;
    };

  mkVariant = {
    directories,
    name,
  }: let
    write = target: tag: json "${name}-${target}.json" profile.${tag};
    files = {
      extension = listToAttrs (
        concatMap (extension:
          map (name: {
            name = "${directories.extension}/${name}";
            value.source = concat {
              root = extension;
              stem = ["share" "vscode" "extensions" name];
            };
          }) (mkExtension extension))
        profile.extensions
      );
      settings = write "settings" "userSettings";
      keybindings = write "keybindings" "keybindings";
    };
  in {inherit directories files;};
in
  if cfg.insiders
  then
    mkVariant {
      name = "vscode-insiders";
      directories = {
        extension = mkHome [".vscode-insiders" "extensions"];
        configuration = mkHome [".config" "Code - Insiders" "User"];
      };
    }
  else
    mkVariant {
      name = "vscode";
      directories = {
        extension = mkHome [".vscode" "extensions"];
        configuration = mkHome [".config" "Code" "User"];
      };
    }

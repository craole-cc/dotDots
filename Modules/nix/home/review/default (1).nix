{
  config,
  apps,
  top,
  __,
  ...
}: let
  #! Verify every __ path below; names outside your original inherit list are guesses.
  inherit (__.attrsets.construction) optionalAttrs mergeAttrsList;
  inherit (__.attrsets.transformation) mapAttrs concatMapAttrs;
  inherit (__.filesystem.traversal) importAllPaths;
  inherit (__.content.emptiness) isNotEmpty;
  inherit (__.lists.access) elemAt head length;
  inherit (__.lists.construction) concatLists optional;
  inherit (__.lists.transformation) filter imap0;
  inherit (__.modules.construction) mkConfig mkContext mkDefault;
  inherit (__.options.construction) mkOption;
  inherit (__.types.combinators) attrsOf listOf nullOr submodule;
  inherit (__.types.primitives) anything str;

  dom = "environment";
  mod = "applications";
  context = mkContext {inherit config dom mod;};
  inherit (context) cfg;

  #? exported variable name -> selection key
  selectionKeys = {
    TERMINAL = "terminal";
    BROWSER = "browser";
    EDITOR = "editor";
    VISUAL = "ide";
    EXPLORER = "explorer";
  };

  # TODO(remove): drop the PRI/SEC/TER aliases once no consumer reads them.
  roleSuffixes = ["PRI" "SEC" "TER"];

  # Entries without a command are dropped *before* numbering, so indices
  # (and therefore _1/_PRI etc.) never have gaps.
  mkSelectionVariables = prefix: entries: let
    usable = filter (entry: isNotEmpty entry.command) entries;

    mkEntryVariables = index: entry: let
      suffixes =
        [(toString (index + 1))]
        ++ optional (index < length roleSuffixes) (elemAt roleSuffixes index);
    in
      map (suffix: {
        "${prefix}_${suffix}" = entry.command;
        "${prefix}_${suffix}_NAME" = entry.name;
      })
      suffixes;
  in
    optionalAttrs (usable != []) {${prefix} = (head usable).command;}
    // mergeAttrsList (concatLists (imap0 mkEntryVariables usable));

  variables =
    concatMapAttrs
    (prefix: key: mkSelectionVariables prefix cfg.selections.${key})
    selectionKeys;

  entryType = submodule {
    freeformType = attrsOf anything;
    options = {
      name = mkOption {
        description = "Display name of the application";
        type = str;
      };
      command = mkOption {
        description = "Command used to launch the application";
        type = nullOr str;
        default = null;
      };
    };
  };
in
  (mkConfig {
    inherit context;
    predicate = true;
    options = {
      selections = mkOption {
        description = "Application selections used to generate session variables";
        type = attrsOf (listOf entryType);
        default = {inherit (apps) terminal browser editor ide explorer;};
      };
      variables = mkOption {
        description = ''
          Session variables derived from the selected applications

          Every selection receives an indexed variable. Named role suffixes remain
          aliases for the first three entries during migration (PRI/SEC/TER).

          This supports backward compatibility during a phased migration.
        '';
        default = variables;
        type = attrsOf str;
        readOnly = true;
        internal = true;
      };
    };

    outputs = {
      home.sessionVariables = mapAttrs (_name: mkDefault) cfg.variables;
    };
  })
  // {
    imports = (importAllPaths ./.).value;
  }

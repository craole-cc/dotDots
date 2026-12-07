{
  config,
  apps,
  top,
  __,
  ...
}: let
  dom = "environment";
  mod = "applications";
  context = mkContext {inherit config dom mod;};

  inherit (context) cfg;
  inherit (__.attrsets.access) foldlAttrs;
  inherit (__.attrsets.construction) optionalAttrs;
  inherit (__.attrsets.transformation) mapAttrs;
  inherit (__.filesystem.traversal) importAllPaths;
  inherit (__.content.emptiness) isNotEmpty;
  inherit (__.lists.access) elemAt last;
  inherit (__.lists.aggregation) foldl';
  inherit (__.lists.construction) concatLists;
  inherit (__.lists.predicates) all;
  inherit (__.lists.transformation) imap0;
  inherit (__.modules.construction) mkConfig mkContext mkDefault;
  inherit (__.options.construction) mkOption mkOptionType;
  inherit (__.types.combinators) attrsOf listOf;
  inherit (__.types.predicates) isAttrs isList;
  inherit (__.types.primitives) anything str;

  variables = let
    roleSuffixes = ["PRI" "SEC" "TER"];
    mkVariables = fn:
      foldl' (
        acc: {
          name,
          key,
        }:
          acc // fn name cfg.selections.${key}
      ) {}
      [
        #? (exported name, selection key)
        {
          name = "TERMINAL";
          key = "terminal";
        }
        {
          name = "BROWSER";
          key = "browser";
        }
        {
          name = "EDITOR";
          key = "editor";
        }
        {
          name = "VISUAL";
          key = "ide";
        }
        {
          name = "EXPLORER";
          key = "explorer";
        }
        # {
        #   name = "FILE_MANAGER";
        #   key = "explorer";
        # }
      ];
  in
    (
      mkVariables (
        name: entries:
          optionalAttrs (entries != [])
          {${name} = (elemAt entries 0).command;}
      )
    )
    // (
      mkVariables (prefix: entries:
        foldl' (acc: entry: acc // entry) {} (
          imap0 (
            index: entry:
              optionalAttrs (isNotEmpty (entry.command or null)) (
                let
                  mkPrefixed = suffix: {
                    "${prefix}_${suffix}" = entry.command;
                    "${prefix}_${suffix}_NAME" = entry.name;
                  };
                  base = mkPrefixed (toString (index + 1));
                  role =
                    optionalAttrs (index < 3)
                    (mkPrefixed (elemAt roleSuffixes index));
                in
                  base // role
              )
          )
          entries
        ))
    );

  mergeOutput = values:
    if all isAttrs values
    then
      foldl' (
        merged: value:
          foldlAttrs (
            result: name: item:
              result
              // {
                ${name} =
                  if result ? ${name}
                  then mergeOutput [result.${name} item]
                  else item;
              }
          )
          merged
          value
      ) {}
      values
    else if all isList values
    then concatLists values
    else last values;
in
  (mkConfig {
    inherit context;
    predicate = true;
    options = {
      selections = mkOption {
        description = "Normalised application selections used to generate session variables";
        type = attrsOf (listOf (attrsOf anything));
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
      };
    };

    outputs = {
      home.sessionVariables = mapAttrs (_name: mkDefault) cfg.variables;
    };
  })
  // {
    imports =
      [
        {
          options.${top} = {
            defaults = mkOption {
              description = "Schema-derived default dotDots input values";
              default = {};
              type = anything;
            };
            updates = mkOption {
              description = "Sparse dotDots input values differing from defaults";
              default = {};
              type = anything;
            };

            outputs = mkOption {
              description = "Sparse effective Home Manager configuration outputs";
              default = {};
              type = mkOptionType {
                name = "home output";
                description = "recursively merged Home Manager output";
                check = _: true;
                merge = _: definitions: mergeOutput (map (definition: definition.value) definitions);
              };
            };
          };
        }
      ]
      ++ (importAllPaths ./.).value;
  }

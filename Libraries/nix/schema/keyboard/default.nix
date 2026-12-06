{__, ...}: let
  inherit (__.attrsets.access) attrNames;
  inherit (__.attrsets.aggregation) recursiveUpdate;
  inherit (__.attrsets.construction) listToAttrs optionalAttrs;
  inherit (__.attrsets.transformation) mapAttrs;
  inherit (__.lists.access) elemAt head length tail;
  inherit (__.lists.aggregation) concatMap foldl';
  inherit (__.lists.selection) filter;
  inherit (__.lists.construction) optional optionals;
  inherit (__.lists.predicates) any;
  inherit (__.lists.transformation) imap0;
  inherit (__.strings.construction) concatStringsSep fromJSON splitString;
  inherit (__.strings.transformation) toUpper;
  inherit (__.types.predicates) isAttrs isList;

  inherit (import ./applications.nix) categories legacyAliases;
  ranks = ["primary" "secondary" "tertiary"];

  normalizeValue = value:
    if isList value
    then map normalizeValue value
    else if isAttrs value
    then let
      normalized =
        mapAttrs (
          name: child:
            if name == "mod" || name == "modifier"
            then
              if child == null
              then null
              else
                concatStringsSep " " (filter (part: part != "") (map toUpper (
                  if isList child
                  then child
                  else splitString " " child
                )))
            else normalizeValue child
        )
        value;
    in
      normalized
      // (
        optionalAttrs
        (
          normalized ? key
          && ((normalized.modifier or null) != null)
          && ((normalized.mod or null) == null)
        )
        {mod = normalized.modifier;}
      )
    else value;

  normalizeBinding = binding: let
    normalized = normalizeValue binding;
  in
    normalized
    // (
      optionalAttrs
      (
        ((normalized.modifier or null) != null)
        && ((normalized.mod or null) == null)
      )
      {mod = normalized.modifier;}
    )
    // (
      optionalAttrs
      (
        ((normalized.action or null) != null)
        && ((normalized.kind or null) == null)
      )
      {kind = "exec";}
    );

  mergeBindings = previous: declared:
    if isList declared
    then
      imap0 (index: binding:
        recursiveUpdate (
          if isList previous && index < length previous
          then elemAt previous index
          else optionalAttrs (isAttrs previous && index == 0) previous
        )
        binding)
      declared
    else if isList previous
    then
      if previous == []
      then declared
      else [(recursiveUpdate (head previous) declared)] ++ (tail previous)
    else recursiveUpdate previous declared;

  indexed = bindings:
    listToAttrs (filter (entry: entry != null) (imap0 (index: binding:
      if !(binding.enable or true) || (binding.kind or "exec") != "scratchpad"
      then null
      else {
        name = toString (index + 1);
        value = {
          key = binding.key or null;
          mod = binding.mod or null;
          command = binding.command or null;
          description = binding.description or "";
          application =
            if (binding.application or null) != null
            then binding.application
            else index + 1;
        };
      })
    bindings));

  legacyScratchpad = spec: let
    ranked = listToAttrs (map (entry: {
      name = toString (entry.index + 1);
      value = (removeAttrs (normalizeBinding spec.${entry.rank}) ["modifier"]) // {application = entry.index + 1;};
    }) (filter (entry: spec ? ${entry.rank}) (imap0 (index: rank: {inherit index rank;}) ranks)));
    explicit = mapAttrs (index: entry:
      (removeAttrs (normalizeBinding entry) ["modifier"])
      // {
        application =
          if (entry.application or null) != null
          then entry.application
          else fromJSON index;
      }) (spec.entries or {});
  in
    (removeAttrs spec ranks) // {entries = recursiveUpdate ranked explicit;};

  applyScope = previous: requested: let
    scope = normalizeValue requested;
    declarations = mapAttrs (
      group: value:
        if isList value
        then
          imap0 (
            index: binding: let
              normalized = normalizeBinding binding;
              previousBindings = previous.bindings.${group} or [];
              inheritedBinding = optionalAttrs (
                isList previousBindings && (index < length previousBindings)
              ) (elemAt previousBindings index);
              applicationBinding =
                {
                  kind = "scratchpad";
                  action = null;
                }
                // inheritedBinding
                // normalized;
            in
              if categories ? ${group}
              then
                applicationBinding
                // {
                  application =
                    if (applicationBinding.application or null) != null
                    then applicationBinding.application
                    else index + 1;
                }
              else normalized
          )
          value
        else normalizeBinding value
    ) (scope.bindings or {});
    replacedAliases = concatMap (
      group:
        optionals (
          (isList declarations.${group})
          && (categories ? ${group} || any (binding: (binding.key or null) != null) declarations.${group})
        ) (legacyAliases.${group} or [])
    ) (attrNames declarations);
    inherited = removeAttrs (previous.bindings or {}) replacedAliases;
    bindings =
      inherited
      // mapAttrs (group: value: mergeBindings (inherited.${group} or {}) value)
      declarations;
    scratchpadLists = listToAttrs (concatMap (
      group:
        optional
        (categories ? ${group} && isList bindings.${group})
        {
          name = categories.${group};
          value.entries = indexed bindings.${group};
        }
    ) (attrNames declarations));
  in
    (recursiveUpdate previous scope)
    // {
      inherit bindings;
      scratchpads =
        recursiveUpdate ((previous.scratchpads or {}) // scratchpadLists)
        (mapAttrs (_: legacyScratchpad) (scope.scratchpads or {}));
    };

  finaliseKeyboard = keyboard: let
    normalized = normalizeValue keyboard;
    scratchpads = mapAttrs (_: legacyScratchpad) (normalized.scratchpads or {});
  in
    normalized // {inherit scratchpads;};

  mergeKeyboards = scopes: finaliseKeyboard (foldl' applyScope {} scopes);
  normalizeKeyboard = keyboard: mergeKeyboards [keyboard];
in {inherit mergeKeyboards normalizeKeyboard;}

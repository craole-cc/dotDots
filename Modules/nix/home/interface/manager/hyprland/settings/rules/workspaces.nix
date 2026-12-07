{
  lix,
  keyboard,
  ...
}: let
  inherit (lix.lists.construction) range;
  inherit (lix.lists.predicates) isIn;
  inherit (lix.lists.transformation) flatten;
  inherit (lix.strings.construction) optionalString;
  inherit (keyboard) mod;
  inherit (lix.lists.aggregation) concatMap;
  inherit (lix.attrsets.transformation) mapAttrsToList;

  numWorkspaces = map toString (range 0 9);
  fnWorkspaces = map (num: "F${toString num}") (range 1 12);

  directions = let
    left = "l";
    right = "r";
    up = "u";
    down = "d";
  in {
    inherit left right up down;
    h = left;
    l = right;
    k = up;
    j = down;
  };

  mkWorkspaceVariant = {
    command,
    class,
    workspace,
    key,
    extraMod ? "",
    workdir ? null,
  }: let
    cmd =
      if workdir != null
      then
        if
          (isIn class [
            "foot"
            "feet"
            "com.mitchellh.ghostty"
            "yazi"
          ])
        then ''${command} --working-directory="${workdir}"''
        else "cd ${workdir} && ${command}"
      else command;

    moveScript = "for i in {1..10}; do sleep 0.3; hyprctl dispatch movetoworkspacesilent 'special:${workspace},class:^(${class})$' 2>/dev/null | grep -q 'ok' && break; done";
    modStr = "${mod}${optionalString (extraMod != "") " ${extraMod}"}";
  in {
    bind = "${modStr},${key},togglespecialworkspace,${workspace}";
    exec =
      if (class == "microsoft-edge")
      then ''sh -c "${cmd} & ${moveScript}"''
      else "[workspace special:${workspace} silent] ${cmd}";
    rule = [
      "workspace special:${workspace} silent, match:class ^(${class})$"
      "suppress_event fullscreen maximise, match:class ^(${class})$"
    ];
  };

  mkWorkspace = name: {
    key,
    primary,
    secondary,
    workdir ? null,
  }: [
    (mkWorkspaceVariant {
      inherit (primary) command class;
      inherit key workdir;
      workspace = name;
      extraMod = "ALT";
    })
    (mkWorkspaceVariant {
      inherit (secondary) command class;
      inherit key workdir;
      workspace = "${name}Alt";
      extraMod = "ALT SHIFT";
    })
  ];

  specialWorkspaces = {
    # browser = {
    #   inherit (browser) primary secondary;
    #   key = "B";
    # };
    # editor = {
    #   inherit (editor) primary secondary;
    #   key = "C";
    # };
    # explorer = {
    #   inherit (explorer) primary secondary;
    #   key = "E";
    #   workdir = "$HOME";
    # };
    # terminal = {
    #   inherit (terminal) primary secondary;
    #   key = "GRAVE";
    #   workdir = "$DOTS";
    # };
  };

  allVariants = flatten (mapAttrsToList mkWorkspace specialWorkspaces);

  mkDirectionalBinds = {
    modifier ? mod,
    action,
  }:
    mapAttrsToList (key: dir: "${modifier},${key},${action},${dir}") directions;
in {
  specialWorkspaceNames = flatten (
    mapAttrsToList (name: _: [name "${name}Alt"]) specialWorkspaces
  );
  windowrule = concatMap (variant: variant.rule) allVariants;
  exec-once = map (variant: variant.exec) allVariants;

  bind = flatten [
    (map (variant: variant.bind) allVariants)
    (
      concatMap (
        num: let
          workspace =
            if num == "0"
            then "10"
            else num;
        in [
          "${mod},${num},workspace,${workspace}"
          "${mod} SHIFT,${num},movetoworkspacesilent,${workspace}"
        ]
      )
      numWorkspaces
    )
    (
      concatMap (num: [
        "${mod},${num},workspace,name:${num}"
        "${mod} SHIFT,${num},movetoworkspacesilent,name:${num}"
      ])
      fnWorkspaces
    )
    (mkDirectionalBinds {action = "movefocus";})
    (mkDirectionalBinds {
      modifier = "${mod} SHIFT";
      action = "swapwindow";
    })
    (mkDirectionalBinds {
      modifier = "${mod} CTRL";
      action = "movewindoworgroup";
    })
    (mkDirectionalBinds {
      modifier = "${mod} ALT";
      action = "focusmonitor";
    })
    (mkDirectionalBinds {
      modifier = "${mod} ALT SHIFT";
      action = "movecurrentworkspacetomonitor";
    })
  ];
}

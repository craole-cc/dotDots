{
  config,
  __,
  ...
} @ args: let
  inherit (__.attrsets.access) getAttr;
  inherit (__.attrsets.transformation) mapAttrs;
  inherit (__.attrsets.aggregation) mergeSafe;
  inherit (__.lists.aggregation) concatMap;
  inherit (__.filesystem.primitives) concat;
  inherit (__.strings.transformation) escapeShellArg;

  icons = let
    themes = config.themes.icons;
  in {
    dark = rec {
      theme = themes.dark.name;
      name = escapeShellArg theme;
      source = concat {
        root = themes.dark.package;
        stem = ["share" "icons" theme];
      };
    };
    light = rec {
      theme = themes.light.name;
      name = escapeShellArg theme;
      source = "${themes.light.package}/share/icons/${theme}";
    };
    #? Build-time default: match the configured mode so a fresh login is
    #? consistent. Runtime switches update the icon theme through
    #? `sync-themes` (gsettings/dconf), which GTK apps follow.
    resolved =
      if ((args.style or {}).mode or "dark") == "light"
      then themes.light
      else themes.dark;
  };
  cursors =
    mapAttrs (_mode: resolved: rec {
      theme = resolved.name;
      name = escapeShellArg theme;
      source = "${resolved.package}/share/icons/${theme}";
      inherit (resolved) size;
    })
    config.themes.cursors;

  mkThemeModals = {
    modes ? ["dark" "light"],
    types ? ["icons" "cursors"],
  }: let
    mk = mode: type: let
      selected = getAttr mode (getAttr type {inherit icons cursors;});
    in {"icons/${selected.theme}" = {inherit (selected) source;};};
  in
    concatMap (type: map (mode: mk mode type) modes) types;

  dataFile = mergeSafe (mkThemeModals {});

  resolved = {inherit (config.themes) cursors icons;};
in
  {inherit cursors dataFile icons resolved;}
  // (import ./accent.nix args)
  // (import ./catppuccin.nix args)
  // (import ./foot.nix args)
  // (import ./ghostty.nix args)
  // (import ./helix.nix args)
  // (import ./hermes.nix args)
  // (import ./kitty.nix args)
  // (import ./yazi.nix args)

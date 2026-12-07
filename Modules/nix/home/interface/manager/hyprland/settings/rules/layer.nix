{lix, ...}: let
  inherit (lix.strings.construction) concat;
  toRegex = list: "^(${concat "|" list})$";
  common = [
    "ags"
    "calendar"
    "notifications"
    "osd"
    "system-menu"
    "anyrun"
    "vicinae"
    "caelestia:launcher"
  ];
  panels = [
    "bar"
    "gtk-layer-shell"
  ];
  layers = common ++ panels;
in {
  layerrule = [
    "blur on, match:namespace ${toRegex layers}"
    "xray on, match:namespace ${toRegex panels}"
    "ignore_alpha 0.2, match:namespace ${toRegex panels}"
    "ignore_alpha 0.5, match:namespace ${toRegex (common ++ ["music"])}"
  ];
}

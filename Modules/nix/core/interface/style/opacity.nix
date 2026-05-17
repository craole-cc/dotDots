{
  config,
  host,
  lib,
  lix,
  top,
  ...
}: let
  dom = "interface";
  mod = "style";
  sub = "opacity";
  cfg = config.${top}.${dom}.${mod}.${sub};

  inherit (lib.attrsets) recursiveUpdate;
  inherit (lib.options) literalExpression mkEnableOption mkOption;
  inherit (lib.modules) mkIf;
  inherit (lib.types) attrsOf anything float;
  inherit (lix.modules.core.style) resolveOpacity;

  user = host.users.data.primary.interface.style.opacity or {};
  seed = let
    default = {
      terminal = 0.9;
      popups = 0.95;
    };
  in {
    # inherit (default) terminal popups;
    light = default;
    dark = default;
  };

  types.opacity = submodule {
    options = {
      terminal = mkOption {
        description = "Terminal background opacity (0.0-1.0)";
        type = float;
      };
      popups = mkOption {
        description = "Popup/overlay background opacity (0.0-1.0)";
        type = float;
      };
    };
  };
in {
  options.${top}.${dom}.${mod}.${sub} = {
    enable = mkEnableOption sub // {default = true;};

    light = mkOption {
      description = "Opacity values for the light polarity";
      default = user.light or seed.light;
      defaultText = literalExpression ''
        host.users.data.primary.interface.style.opacity.light or
          { terminal = 0.9; popups = 0.95; }
      '';
      type = types.opacity;
    };

    dark = mkOption {
      description = "Opacity values for the dark polarity";
      default = user.dark or seed.dark;
      defaultText = literalExpression ''
        host.users.data.primary.interface.style.opacity.dark or
          { terminal = 0.9; popups = 0.95; }
      '';
      type = types.opacity;
    };
  };
}

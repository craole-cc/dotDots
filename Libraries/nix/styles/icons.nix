{__, ...}: let
  meta = let
    doc = ''
      Icon resolution (Layer 3).

      Builds icon outputs as either one polarity (`mkOne`) or both polarities
      (`mkPair`). Empty icon input falls back to Candy Icons. Registry entries
      support normalized alias lookup. Family entries resolve to the closest
      matching icon in the same family for the requested polarity.

      Depends on: styles.registry, attrsets.resolution.
    '';
    alias = {
      mkIcon = mkOne;
      mkIcons = mkPair;
    };
    exports = {
      local = {inherit data mkOne mkPair types;} // alias;
      inherit alias;
    };
  in {
    inherit doc exports;
  };

  inherit (__.attrsets.access) attrNames;
  inherit (__.attrsets.predicates) hasAttr;
  inherit (__.attrsets.resolution) getPackage;
  inherit (__.content.emptiness) isNotEmpty;
  inherit (__.debug.assertions) withContext;
  inherit (__.lists.access) elemAt;
  inherit (__.lists.selection) filter;
  inherit (__.options.construction) mkOption;
  inherit (__.styles.registry) mkData mkPolarity;
  inherit (__.types.combinators) nullOr submodule;
  inherit (__.types.primitives) package str;
  inherit (__.types.predicates) isAttrs;

  data = mkData {
    domain = "icons";
    seed = {icon = "candy-icons";};
    groupBy = ["byFamily"];
  };
  inherit (data) seed normalize groups;
  inherit (data.resolved) lookup;

  types = let
    common = submodule {
      options = {
        name = mkOption {
          description = "Icon theme canonical registry key";
          type = nullOr str;
          default = null;
        };
        package = mkOption {
          description = "Icon theme package";
          type = nullOr package;
          default = null;
        };
      };
    };
  in {
    icon = {
      core = common;
      home = common;
    };
  };

  mkOne = {
    pkgs,
    polarity ? "dark",
    icon ? null,
  }: let
    fn = {
      name = "icons.mkOne";
      context = "building icon theme for ${polarity}";
    };
    entry = normalize {
      inherit lookup polarity seed;
      value = icon;
      fallback = seed.icon;
    };
  in
    if isAttrs entry && hasAttr "family" entry
    then let
      candidates = groups.byFamily.${entry.family} or {};
      candidate = let
        samePolarity = filter (
          name: let
            item = candidates.${name};
          in
            if isAttrs (item.polarity or null)
            then hasAttr polarity item.polarity
            else true
        ) (attrNames candidates);
      in
        if isNotEmpty samePolarity
        then lookup (elemAt samePolarity 0)
        else null;
      resolved =
        if isNotEmpty candidate
        then candidate
        else lookup seed.icon;
    in
      if isAttrs (resolved.polarity or null)
      then let
        variant = assert withContext {
          inherit (fn) name context;
          assertion = hasAttr polarity resolved.polarity;
          message = "polarity-aware icon entry missing `${polarity}` key";
        };
          resolved.polarity.${polarity};
      in
        assert withContext {
          inherit (fn) name context;
          assertion = hasAttr "name" variant;
          message = "resolved polarity icon entry has no `name`";
        }; {
          inherit (variant) name;
          package = getPackage {
            inherit pkgs;
            target = resolved.package;
          };
        }
      else if hasAttr "name" resolved && hasAttr "package" resolved
      then {
        inherit (resolved) name;
        package = getPackage {
          inherit pkgs;
          target = resolved.package;
        };
      }
      else
        assert withContext {
          inherit (fn) name context;
          assertion = false;
          message = "resolved icon entry is invalid";
        }; null
    else
      assert withContext {
        inherit (fn) name context;
        assertion = false;
        message = "normalized icon entry is invalid";
      }; null;

  mkPair = mkPolarity.pair {
    fn = mkOne;
    args = ["pkgs" "icon"];
  };
in
  meta.exports.local
  // {
    __docs = meta.doc;
    __rootAliases = meta.exports.alias;
  }

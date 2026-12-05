{__, ...}: let
  meta = let
    doc = ''
      Cursor resolution (Layer 3).

      Builds cursor outputs as either one polarity (`mkOne`) or both polarities
      (`mkPair`). Empty cursor input falls back to generated Catppuccin cursors.
      Registry entries support normalized alias lookup. Family entries resolve
      to the closest matching cursor in the same family for the requested
      polarity.

      Depends on: styles.registry, styles.catppuccin, attrsets.resolution.
    '';
    alias = {
      mkCursor = mkOne;
      mkCursors = mkPair;
    };
    exports = {
      local =
        {
          inherit
            data
            mkOne
            mkPair
            types
            ;
        }
        // alias;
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
  inherit (__.types.primitives) int package str;
  inherit (__.types.predicates) isAttrs;

  mkCatppuccin = __.styles.catppuccin.cursors.mkOne;

  data = mkData {
    path = ./.;
    domain = "cursors";
    seed = {
      size = 24;
    };
    # groupBy = ["byFamily"];
  };
  inherit (data) seed normalize groups;
  inherit (data.resolved) lookup;

  types = let
    common = submodule {
      options = {
        name = mkOption {
          description = "Cursor theme name";
          type = nullOr str;
          default = null;
        };
        package = mkOption {
          description = "Cursor theme package";
          type = nullOr package;
          default = null;
        };
        size = mkOption {
          description = "Cursor size in pixels";
          type = int;
          default = 24;
        };
      };
    };
  in {
    polarity = {
      core = common;
      home = common;
    };
  };

  mkOne = {
    pkgs,
    polarity ? "dark",
    cursor ? null,
    accent ? null,
    flavor ? null,
    size ? seed.size,
  }: let
    fn = {
      name = "cursors.mkOne";
      context = "building cursor theme for ${polarity}";
    };

    entry = normalize {
      inherit polarity lookup;
      value = cursor;
    };
  in
    if entry == null
    then
      mkCatppuccin {
        inherit
          pkgs
          polarity
          accent
          flavor
          size
          ;
      }
    else if isAttrs entry && ((entry.generated or false) || (entry.family or null) == "catppuccin")
    then
      mkCatppuccin {
        inherit
          pkgs
          polarity
          accent
          flavor
          size
          ;
      }
    else if isAttrs entry && hasAttr "family" entry
    then let
      candidates = groups.byFamily.${entry.family} or {};

      candidate = let
        samePolarity = filter (
          name: let
            item = candidates.${name};
          in
            if isAttrs (item.polarity or null)
            then hasAttr polarity item.polarity
            else (item.polarity or null) == polarity || (item.polarity or null) == null
        ) (attrNames candidates);
      in
        if isNotEmpty samePolarity
        then lookup (elemAt samePolarity 0)
        else null;

      resolved =
        if candidate != null
        then candidate
        else null;
    in
      if resolved == null
      then
        mkCatppuccin {
          inherit
            pkgs
            polarity
            accent
            flavor
            size
            ;
        }
      else if (resolved.family or null) == "catppuccin"
      then
        mkCatppuccin {
          inherit
            pkgs
            polarity
            accent
            flavor
            size
            ;
        }
      else if isAttrs (resolved.polarity or null)
      then let
        variant = assert withContext {
          inherit (fn) name context;
          assertion = hasAttr polarity resolved.polarity;
          message = "polarity-aware cursor entry missing `${polarity}` key";
        };
          resolved.polarity.${polarity};
      in
        assert withContext {
          inherit (fn) name context;
          assertion = hasAttr "name" variant;
          message = "resolved polarity cursor entry has no `name`";
        }; {
          inherit (variant) name;
          package = getPackage {
            inherit pkgs;
            target = resolved.package;
          };
          inherit size;
        }
      else if hasAttr "name" resolved && hasAttr "package" resolved
      then {
        inherit (resolved) name;
        package = getPackage {
          inherit pkgs;
          target = resolved.package;
        };
        inherit size;
      }
      else
        assert withContext {
          inherit (fn) name context;
          assertion = false;
          message = "resolved cursor entry is invalid";
        }; null
    else if isAttrs entry && isAttrs (entry.polarity or null)
    then let
      variant = assert withContext {
        inherit (fn) name context;
        assertion = hasAttr polarity entry.polarity;
        message = "polarity-aware cursor entry missing `${polarity}` key";
      };
        entry.polarity.${polarity};
    in
      assert withContext {
        inherit (fn) name context;
        assertion = hasAttr "name" variant && hasAttr "package" entry;
        message = "resolved polarity cursor entry is invalid";
      }; {
        inherit (variant) name;
        package = getPackage {
          inherit pkgs;
          target = entry.package;
        };
        inherit size;
      }
    else if isAttrs entry && hasAttr "name" entry && hasAttr "package" entry
    then {
      inherit (entry) name;
      package = getPackage {
        inherit pkgs;
        target = entry.package;
      };
      inherit size;
    }
    else
      assert withContext {
        inherit (fn) name context;
        assertion = false;
        message = "normalized cursor entry is invalid";
      }; null;

  mkPair = mkPolarity.pair {
    fn = mkOne;
    args = [
      "pkgs"
      "cursor"
      "accent"
      "flavor"
      "size"
    ];
  };
in
  meta.exports.local
  // {
    __docs = meta.doc;
    __rootAliases = meta.exports.alias;
  }

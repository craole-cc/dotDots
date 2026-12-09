{__, ...}: let
  meta = let
    doc = ''
      Style registry helpers.

      Provides the reusable style-side registry façade on top of the shared
      source-registry libraries. It handles style source loading, normalized
      registry construction, category lookups, polarity selection, and the
      grouped query views consumed by the icon, cursor, and theme layers.

      Depends on: sources.registry.{construction,io,predicates,resolution},
      attrsets, lists, strings, types.
    '';
    functions = {
      inherit
        flatten
        isRegistry
        isRegistryAttrset
        lookupByCategory
        mkData
        mkPolarity
        mkRegistry
        mkSource
        normalize
        ;
    };
    exports = {
      local =
        functions
        // {
          inherit data;
        };
      alias = {
        isRegistryAttrset = isRegistry;
      };
    };
  in {
    inherit doc exports functions;
  };

  inherit (__.attrsets.access) attrNames attrValues getAttr;
  inherit (__.attrsets.predicates) hasAttr;
  inherit (__.attrsets.construction) genAttrs listToAttrs;
  inherit (__.attrsets.transformation) filterAttrs mapAttrs;
  inherit (__.types.predicates) isEmpty isNotEmpty;
  inherit (__.debug.assertions) withContext;
  inherit (__.lists.access) elemAt length;
  inherit (__.lists.aggregation) concatMap;
  inherit (__.lists.construction) toList;
  inherit (__.lists.predicates) isList isIn;
  inherit (__.lists.selection) filter;
  inherit (__.lists.transformation) unique;
  inherit (__.strings.construction) concat optionalString toDomainName;
  inherit (__.strings.transformation) toTitleCase wrap;
  inherit (__.types.access) typeOf;
  inherit (__.types.predicates) isAttrs isFunction isString;
  sourceImport = __.sources.registry.io.importRegistry;
  sourceIsRegistry = __.sources.registry.predicates.isRegistryAttrs;
  sourceMkRegistry = __.sources.registry.construction.mkRegistry;
  sourceFlatten = __.sources.registry.construction.flatten;
  sourceNormalize = __.sources.registry.resolution.normalize;

  data = mkData {};

  mkData = {
    owner ? "mkData",
    path ? ./.,
    domain ? null,
    seed ? {},
    entries ? null,
    groups ? null,
    queries ? null,
    from ? null,
    groupBy ? [],
    queryBy ? [],
  }: let
    source = mkSource {
      inherit
        domain
        owner
        path
        entries
        groups
        queries
        from
        ;
    };

    registry = mkRegistry {
      inherit
        seed
        owner
        source
        groupBy
        queryBy
        ;
    };

    analysis = mkAnalysis {
      inherit
        owner
        registry
        groupBy
        queryBy
        ;
    };
  in {
    inherit analysis seed source;
    inherit registry;
    resolved = registry;
    inherit (source) name path raw;
    inherit (registry) normalize;
    inherit (analysis) groups;
    inherit (analysis) queries;
  };

  mkSource = {
    owner ? "mkSource",
    path ? ./.,
    domain ? null,
    entries ? null,
    groups ? null,
    queries ? null,
    from ? null,
  }: let
    domainName =
      if isNotEmpty domain
      then toDomainName domain
      else null;

    raw = (sourceImport path).value;
    explicit = filter isNotEmpty [
      entries
      groups
      queries
      from
    ];

    name =
      if isNotEmpty domainName
      then domainName
      else baseNameOf path;

    value =
      if length explicit == 0
      then
        if isNotEmpty domain && hasAttr domain raw
        then getAttr domain raw
        else if isNotEmpty name && hasAttr name raw
        then getAttr name raw
        else raw
      else
        assert withContext {
          name = owner;
          context = concat " " [
            "resolving"
            "explicit"
            "source"
          ];
          assertion = length explicit == 1;
          message = concat " " [
            "expected at most one of"
            (wrap {
              token = "`";
              input = [
                "entries"
                "groups"
                "queries"
                "from"
              ];
              sep = ", ";
            })
          ];
        };
          if isNotEmpty entries
          then entries
          else if isNotEmpty from
          then from
          else if isNotEmpty groups
          then groups
          else queries;

    source = sourceNormalize {
      inherit path raw value;
      name =
        if isNotEmpty domainName
        then domainName
        else null;
    };
  in
    source;

  normalize = mkSource;

  mkRegistry = {
    owner ? "mkRegistry",
    source,
    seed ? {},
    groupBy ? [],
    queryBy ? [],
  }: let
    #? `seed` holds scalar defaults for this layer (icons.icon, cursors.size),
    #? so it is not merged into the registry entries.
    registry = sourceMkRegistry {
      inherit
        owner
        source
        groupBy
        queryBy
        ;
    };

    lookup = key: let
      matches = filter (name:
        isIn key ([name] ++ (registry.entries.${name}.aliases or [])))
      (attrNames registry.entries);
    in
      if hasAttr key registry.entries
      then getAttr key registry.entries
      else if length matches == 1
      then getAttr (elemAt matches 0) registry.entries
      else if matches == []
      then throw "Unknown style entry '${key}' in registry '${registry.name}'."
      else throw "Ambiguous style alias '${key}' in registry '${registry.name}': ${toString matches}";

    normalize = args @ {
      value,
      polarity ? null,
      key ? null,
      fallback ? null,
      ...
    }: let
      fallback' =
        if args ? fallback
        then fallback
        else if isNotEmpty key && hasAttr key seed
        then getAttr key seed
        else null;

      selected =
        if polarity != null
        then
          if isEmpty value && fallback' != null
          then fallback'
          else
            mkPolarity.selection {
              inherit value polarity;
              domain = registry.name;
            }
        else if isEmpty value && fallback' != null
        then fallback'
        else value;
    in
      if isNotEmpty key && hasAttr key registry.entries
      then getAttr key registry.entries
      else if isString selected
      then lookup selected
      else selected;
  in
    registry
    // {
      inherit lookup normalize;
    };

  flatten = sourceFlatten;

  isRegistry = sourceIsRegistry;
  isRegistryAttrset = isRegistry;

  # groupByFieldFlat = {
  #   entries,
  #   field,
  # }: let
  #   entries' = flatten entries;
  #   keys = unique (filter isString (
  #     map (entry: entry.${field} or null) (attrValues entries')
  #   ));
  # in
  #   genAttrs keys (
  #     key:
  #       filterAttrs
  #       (_: entry: (entry.${field} or null) == key)
  #       entries'
  #   );

  # groupByField = field: registry: let
  #   entries =
  #     concatMap
  #     (domain: attrValues registry.${domain})
  #     (attrNames registry);

  #   keys =
  #     unique
  #     (filter isString (map (entry: entry.${field} or null) entries));
  # in
  #   genAttrs keys (
  #     key:
  #       filterAttrs
  #       (_: domain: isNotEmpty domain)
  #       (
  #         mapAttrs
  #         (
  #           _: entries':
  #             filterAttrs
  #             (_: entry: (entry.${field} or null) == key)
  #             entries'
  #         )
  #         registry
  #       )
  #   );

  # mkSection = {
  #   set,
  #   queries ? {},
  # }:
  #   {all = set;} // queries;

  mkPolarity = {
    pair = input: let
      spec =
        if isFunction input
        then {
          fn = input;
          args = [];
        }
        else input;

      fn = assert withContext {
        name = "mkPolarity.pair";
        context = concat " " [
          "building"
          "polarity"
          "pair"
          "wrapper"
        ];
        assertion =
          isAttrs spec
          && spec ? fn
          && isFunction spec.fn
          && ((spec.args or []) == [] || isList (spec.args or []));
        message = concat " " [
          "expected"
          "a function or an attrset with"
          (wrap {
            token = "`";
            input = "fn";
          })
          "as a function and optional"
          (wrap {
            token = "`";
            input = "args";
          })
          "as a list"
        ];
      };
        spec.fn;

      allowed = (spec.args or []) ++ ["polarity"];

      validate = args: let
        invalid = filter (argName: !(isIn argName allowed)) (attrNames args);
      in
        assert withContext {
          name = "mkPolarity.pair";
          context = concat " " [
            "validating"
            "polarity"
            "pair"
            "arguments"
          ];
          assertion = invalid == [];
          message = concat " " [
            "unexpected arguments"
            (wrap {
              token = "`";
              input = invalid;
              sep = ", ";
            })
            "- allowed:"
            (wrap {
              token = "`";
              input = spec.args or [];
              sep = ", ";
            })
          ];
        }; args;
    in
      args: let
        checked = validate args;
      in {
        light = fn (checked // {polarity = "light";});
        dark = fn (checked // {polarity = "dark";});
      };

    selection = {
      value,
      polarity,
      domain ? "value",
    }: let
      fn = {
        name = concat "." [
          domain
          "selectByPolarity"
        ];
        context = concat " " [
          "selecting"
          polarity
          domain
          "input"
        ];
      };

      isConcrete = isAttrs value && ((value ? package) || (value ? name));

      isPolarized = isAttrs value && !isConcrete;
    in
      if value == null
      then null
      else if isString value
      then value
      else if isList value
      then
        assert withContext {
          inherit (fn) name context;
          assertion = length value == 2;
          message = concat " " [
            "list input must have exactly 2 elements"
            (wrap {
              token = "`";
              input = "[darkVal lightVal]";
            })
            "- got"
            (toString (length value))
          ];
        };
          if polarity == "dark"
          then elemAt value 0
          else elemAt value 1
      else if isConcrete
      then value
      else if isPolarized
      then
        assert withContext {
          inherit (fn) name context;
          assertion = hasAttr polarity value;
          message = concat " " [
            domain
            "attrset input is missing"
            (wrap {
              token = "`";
              input = polarity;
            })
          ];
        };
          getAttr polarity value
      else
        assert withContext {
          inherit (fn) name context;
          assertion = false;
          message = concat " " [
            "expected"
            "null, string, list, or attrset,"
            "got"
            (wrap {
              token = "`";
              input = typeOf value;
            })
          ];
        }; null;
  };

  lookupByCategory = name: category: let
    fn = {
      name = "lookupByCategory";
      context = concat " " [
        "looking up registry entry by category"
      ];
    };

    entry = assert withContext {
      inherit (fn) name context;
      assertion = hasAttr name data.raw;
      message = concat " " [
        "unknown style entry"
        (wrap {
          token = "`";
          input = name;
        })
        "in registry"
      ];
    };
      data.raw.${name};
  in
    assert withContext {
      inherit (fn) name context;
      assertion = isIn category (entry.categories or []);
      message = concat " " [
        wrap
        {
          token = "`";
          input = name;
        }
        "does not satisfy category"
        (wrap {
          token = "`";
          input = category;
        })
        "- categories:"
        (wrap {
          token = "`";
          input = entry.categories or [];
          sep = ", ";
        })
      ];
    }; entry;

  mkMembers = {
    kind,
    owner,
    available,
    names,
  }: let
    available' =
      if isList available
      then listToAttrs available
      else if isAttrs available
      then available
      else
        assert withContext {
          name = "mkMembers";
          context = concat " " [
            "normalising"
            kind
            "members for"
            owner
          ];
          assertion = false;
          message = concat " " [
            "expected"
            (wrap {
              token = "`";
              input = "available";
            })
            "as a list of"
            (wrap {
              token = "`";
              input = "{ name, value }";
            })
            "pairs or an attrset"
          ];
        }; {};
  in
    listToAttrs (
      map (memberName: {
        name = memberName;
        value = assert withContext {
          name = concat "." [
            owner
            kind
          ];
          context = concat " " [
            "selecting"
            kind
            memberName
            "for"
            owner
          ];
          assertion = hasAttr memberName available';
          message = concat " " [
            "unknown"
            kind
            wrap
            {
              token = "`";
              input = memberName;
            }
            "- valid:"
            (wrap {
              token = "`";
              input = attrNames available';
              sep = ", ";
            })
          ];
        };
          available'.${memberName};
      })
      names
    );

  mkAggregate = {
    owner ? "mkAggregate",
    source,
    kind,
    field ? null,
    fields ? [],
    flatten ? false,
  }: let
    fn = {
      name = concat "." [
        owner
        kind
      ];
      context = concat " " [
        "building"
        kind
        "aggregate"
        "member"
      ];
    };

    dataset = let
      raw = source;
      flat =
        if isRegistry raw
        #? `flatten` here is the boolean flag, so reach for the module function
        then sourceFlatten raw
        else raw;
    in {
      inherit raw flat;
    };

    target = unique (filter isString ((toList field) ++ fields));

    keyOf = entry: concat "::" (map (fieldName: toString (entry.${fieldName} or "")) target);

    keys = unique (filter isNotEmpty (map keyOf (attrValues dataset.flat)));
  in
    assert withContext {
      inherit (fn) name context;
      assertion =
        isAttrs source
        && isIn kind [
          "group"
          "query"
        ]
        && isNotEmpty target;
      message = concat " " [
        "expected"
        "a non-empty"
        (wrap {
          token = "`";
          input = [
            "field"
            "fields"
          ];
          sep = " or ";
        })
        "input, a valid"
        (wrap {
          token = "`";
          input = "kind";
        })
        ", and an attrset"
        (wrap {
          token = "`";
          input = "source";
        })
      ];
    };
      if flatten
      then genAttrs keys (key: filterAttrs (_: entry: keyOf entry == key) dataset.flat)
      else
        genAttrs keys (
          key:
            filterAttrs (_: namespace: namespace != {}) (
              mapAttrs (_: entries': filterAttrs (_: entry: keyOf entry == key) entries') dataset.raw
            )
        );

  mkMember = args @ {
    kind,
    owner ? "mkMember",
    name ? null,
    value ? null,
    field ? null,
    prefix ? null,
    suffix ? null,
    source ? null,
    flatten ? false,
  }: let
    name' = let
      prefix' = optionalString (isNotEmpty prefix) prefix;
      stem =
        if isNotEmpty name
        then name
        else if isNotEmpty field
        then field
        else "";
      stem' =
        if isEmpty prefix
        then stem
        else toTitleCase stem;
      suffix' = optionalString (isNotEmpty suffix) (toTitleCase suffix);
    in
      concat "" [
        prefix'
        stem'
        suffix'
      ];

    value' =
      if args ? value
      then value
      else
        mkAggregate {
          inherit
            kind
            owner
            field
            source
            flatten
            ;
        };
  in
    assert withContext {
      name = concat "." [
        owner
        kind
      ];
      context =
        if args ? value
        then
          concat " " [
            "building"
            "explicit"
            kind
            "member"
          ]
        else
          concat " " [
            "building"
            "derived"
            kind
            "member"
          ];
      assertion = isNotEmpty name';
      message = concat " " [
        "member input requires a non-empty resolved name"
      ];
    }; {
      name = name';
      value = value';
    };

  mkAnalysis = {
    owner ? "mkAnalysis",
    registry,
    groupBy ? [],
    queryBy ? [],
  }: let
    data = registry.entries;

    group = {
      inherit owner;
      kind = "group";
    };

    query = {
      inherit owner;
      kind = "query";
    };

    mkGroup = args: mkMember (group // args);
    mkGroups = available:
      mkMembers (
        group
        // {
          inherit available;
          names = groupBy;
        }
      );

    mkQuery = args: mkMember (query // args);
    mkQueries = available:
      mkMembers (
        query
        // {
          inherit available;
          names = queryBy;
        }
      );
  in {
    groups = mkGroups [
      (mkGroup {
        prefix = "by";
        name = "Category";
        value = genAttrs (unique (concatMap (entry: entry.categories or []) (attrValues data))) (
          category: filterAttrs (_: entry: isIn category (entry.categories or [])) data
        );
      })
      (mkGroup {
        prefix = "by";
        field = "family";
        source = data;
        flatten = true;
      })
      (mkGroup {
        prefix = "by";
        field = "polarity";
        source = data;
        flatten = true;
      })
    ];

    queries = mkQueries [
      (mkQuery {
        prefix = "has";
        name = "Aliases";
        value = filterAttrs (_: entry: isNotEmpty (entry.aliases or [])) data;
      })
      (mkQuery {
        prefix = "no";
        name = "Aliases";
        value = filterAttrs (_: entry: isEmpty (entry.aliases or [])) data;
      })
      (mkQuery {
        prefix = "has";
        name = "Package";
        value = filterAttrs (_: entry: (entry.package or null) != null) data;
      })
      (mkQuery {
        prefix = "has";
        name = "Variant";
        value = filterAttrs (_: entry: entry ? variant) data;
      })
      (mkQuery {
        prefix = "has";
        name = "Names";
        value = filterAttrs (_: entry: entry ? names) data;
      })
      (mkQuery {
        prefix = "by";
        field = "family";
        source = data;
        flatten = true;
      })
      (mkQuery {
        prefix = "by";
        field = "polarity";
        source = data;
        flatten = true;
      })
    ];
  };
in
  meta.exports.local
  // {
    __docs = meta.doc;
    __rootAliases = meta.exports.alias;
  }

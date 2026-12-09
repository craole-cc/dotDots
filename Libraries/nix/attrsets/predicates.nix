{
  __,
  __moduleRef,
  ...
}: let
  meta = let
    doc = ''
      # Attrset Predicates [Layer 1]

      Predicates for inspecting attribute sets and evaluating enablement
      conditions across nested configuration paths.

      - `isTyped`: detects attribute sets tagged with a `_type` field
      - `anyEnabled` / `allEnabled`: check whether any or all named paths
        under a base path are effectively enabled (direct `true` or `.enable == true`)
      - `waylandEnabled`: composite check across window managers, desktop
        managers, display managers, and an optional interface declaration

      # Dependencies

      - `attrsets.access`       - attrByPath
      - `content.emptiness`     - isNotEmpty
      - `lists.predicates`      - all, any, elem, isList
      - `lists.construction`    - toList
      - `types.predicates`      - isAttrs
      - `debug.module`          - mkModuleDebug
    '';
    functions = {
      inherit
        isTyped
        anyEnabled
        allEnabled
        waylandEnabled
        ;
    };
    exports = {
      local = functions;
      alias = {
        isTypedAttrs = isTyped;
        isAnyEnabledAttrs = anyEnabled;
        isAllEnabledAttrs = allEnabled;
        isWaylandEnabledAttrs = waylandEnabled;
      };
    };
  in {inherit doc exports functions;};

  inherit (__.attrsets.access) attrByPath;
  inherit (__.content.emptiness) isNotEmpty;
  inherit (__.lists.predicates) all any elem isList;
  inherit (__.lists.construction) toList;
  inherit (__.types.predicates) isAttrs;
  inherit (__.debug.module) mkModuleDebug;

  debug = mkModuleDebug __moduleRef;

  # Manual validation helper (replaces types.generators.validate which has a broken elem dependency)
  checkArg = {
    fnName,
    argName,
    desired,
    predicate,
    outcome,
  }:
    if !predicate outcome
    then
      throw (
        debug.withLoc {
          function = fnName;
          message = "`${argName}` must be ${desired}";
          input = outcome;
        }
      )
    else outcome;

  /**
  Check whether a value is a "special" typed attrset - one with a `_type` attribute.

  Used internally to detect tagged union values produced by `lib.types`.

  # Input

  >`any`
  : the value to test

  # Decisions

  - First checks `isAttrs`, then checks for a non-null `_type` attribute.
  - `_type = null` does not count as typed.

  # Output

  >`bool`
  : `true` if the value is an attrset with a non-null `_type` attribute

  # Caveats

  - Only the presence of `_type` matters; its value is not inspected beyond
    being non-null.
  - This is an internal predicate; prefer `types.predicates.isTyped` if
    available in your context.

  # Dependencies

  - `attrsets.predicates` - isAttrs

  # Type
  ```nix
  isTyped :: any -> bool
  ```

  # Examples

  - `isTyped { _type = "option"; }`

  ```nix
  true
  ```

  - `isTyped { foo = "bar"; }`

  ```nix
  false
  ```

  - `isTyped "foo"`

  ```nix
  false
  ```

  - `isTyped { _type = null; }`

  ```nix
  false
  ```

  - `isTyped null`

  ```nix
  false
  ```

  - `isTyped []`

  ```nix
  false
  ```
  */
  isTyped = v: isAttrs v && (v._type or null) != null;

  # True if basePath ++ path is `true` OR has `.enable == true`
  isPathEnabled = {
    attrset,
    basePath,
    path,
  }: let
    fullPath = basePath ++ (toList path);
    direct = attrByPath fullPath false attrset;
    withEnable = attrByPath (fullPath ++ ["enable"]) false attrset;
  in
    (direct == true) || withEnable;

  # Shared argument validation for anyEnabled / allEnabled
  validateArgs = fnName: {
    attrset,
    basePath,
    names,
  }: {
    attrset = checkArg {
      inherit fnName;
      argName = "attrset";
      desired = "an attribute set";
      predicate = isAttrs;
      outcome = attrset;
    };

    basePath = checkArg {
      inherit fnName;
      argName = "basePath";
      desired = "a non-empty list";
      predicate = value: isList value && isNotEmpty value;
      outcome = basePath;
    };

    names = checkArg {
      inherit fnName;
      argName = "names";
      desired = "a non-empty list";
      predicate = value: isList value && isNotEmpty value;
      outcome = names;
    };
  };

  /**
  Check if any of a set of attributes is effectively enabled.

  An entry is considered enabled if either:
  - `basePath ++ (toList name)` is `true`, or
  - `basePath ++ (toList name) ++ ["enable"]` is `true`.

  # Input

  >`attrset`
  : configuration attrset to search; validated as non-empty attrset

  >`basePath`
  : path prefix as list of strings; validated as non-empty list

  >`names`
  : list of names or nested paths (string or [string]) to check; validated as non-empty list

  # Decisions

  - All three arguments are validated via `validateArgs` before any lookup.
  - Each `name` is converted to a path via `toList`, so both `"nginx"` and
    `["nginx"]` are accepted.
  - The check uses `isPathEnabled`, which looks for a direct `true` or an
    `.enable == true` at the resolved path.
  - Returns `true` on the first match (short-circuits via `any`).

  # Output

  >`bool`
  : `true` if at least one name is enabled, `false` otherwise

  # Caveats

  - A missing path yields `false` (via `attrByPath` default).
  - An empty `names` list is rejected by validation.
  - The `basePath` must be a non-empty list; `[]` is rejected.

  # Dependencies

  - `attrsets.access`       - attrByPath
  - `attrsets.predicates`   - isAttrs
  - `content.emptiness`     - isNotEmpty
  - `lists.predicates`      - isList, any
  - `lists.construction`    - toList

  # Type
  ```nix
  anyEnabled :: { attrset :: AttrSet, basePath :: [string], names :: [string | [string]] } -> bool
  ```

  # Examples

  - `anyEnabled { attrset = { services.nginx.enable = true; }; basePath = ["services"]; names = ["nginx" "apache"]; }`

  ```nix
  true
  ```

  - `anyEnabled { attrset = { services.nginx.enable = false; services.apache.enable = false; }; basePath = ["services"]; names = ["nginx" "apache"]; }`

  ```nix
  false
  ```

  - `anyEnabled { attrset = {}; basePath = ["services"]; names = ["nginx"]; }`

  ```nix
  false
  ```

  - Nested path as list

  ```nix
  anyEnabled { attrset = { services.displayManager.gdm.wayland = true; }; basePath = ["services" "displayManager"]; names = [["gdm" "wayland"]]; }
  # => true
  ```
  */
  anyEnabled = {
    attrset,
    basePath,
    names,
  }: let
    fnName = "anyEnabled";
    args = validateArgs fnName {inherit attrset basePath names;};
  in
    any (
      name:
        isPathEnabled {
          inherit (args) attrset;
          inherit (args) basePath;
          path = name;
        }
    )
    args.names;

  /**
  Check if all of a set of attributes are effectively enabled.

  Same notion of "enabled" as `anyEnabled`: direct `true` or `.enable == true`
  at `basePath ++ (toList name)`.

  # Input

  >`attrset`
  : configuration attrset to search; validated as non-empty attrset

  >`basePath`
  : path prefix as list of strings; validated as non-empty list

  >`names`
  : list of names or nested paths (string or [string]) to check; validated as non-empty list

  # Decisions

  - All three arguments are validated via `validateArgs` before any lookup.
  - Each `name` is converted to a path via `toList`.
  - The check uses `isPathEnabled` for each name.
  - Returns `true` only if every name is enabled (short-circuits via `all`).

  # Output

  >`bool`
  : `true` if all names are enabled, `false` otherwise

  # Caveats

  - A missing path yields `false`, causing the overall result to be `false`.
  - An empty `names` list is rejected by validation.
  - The `basePath` must be a non-empty list; `[]` is rejected.

  # Dependencies

  - `attrsets.access`       - attrByPath
  - `attrsets.predicates`   - isAttrs
  - `content.emptiness`     - isNotEmpty
  - `lists.predicates`      - isList, all
  - `lists.construction`    - toList

  # Type
  ```nix
  allEnabled :: { attrset :: AttrSet, basePath :: [string], names :: [string | [string]] } -> bool
  ```

  # Examples

  - `allEnabled { attrset = { services.nginx.enable = true; services.postgresql.enable = true; }; basePath = ["services"]; names = ["nginx" "postgresql"]; }`

  ```nix
  true
  ```

  - `allEnabled { attrset = { services.nginx.enable = true; services.postgresql.enable = false; }; basePath = ["services"]; names = ["nginx" "postgresql"]; }`

  ```nix
  false
  ```

  - Mixed simple and nested paths

  ```nix
  allEnabled { attrset = { services.displayManager.gdm.enable = true; services.displayManager.gdm.wayland = true; }; basePath = ["services" "displayManager"]; names = ["gdm" ["gdm" "wayland"]]; }
  # => true
  ```

  - Direct `false` on nested path

  ```nix
  allEnabled { attrset = { services.displayManager.sddm.enable = true; services.displayManager.sddm.wayland = false; }; basePath = ["services" "displayManager"]; names = ["sddm" ["sddm" "wayland"]]; }
  # => false
  ```
  */
  allEnabled = {
    attrset,
    basePath,
    names,
  }: let
    fnName = "allEnabled";
    args = validateArgs fnName {inherit attrset basePath names;};
  in
    all (
      name:
        isPathEnabled {
          inherit (args) attrset;
          inherit (args) basePath;
          path = name;
        }
    )
    args.names;

  waylandWindowManager = config:
    anyEnabled {
      attrset = config;
      basePath = [
        "wayland"
        "windowManager"
      ];
      names = [
        "hyprland"
        "river"
        "sway"
        "wayfire"
      ];
    }
    || anyEnabled {
      attrset = config;
      basePath = ["programs"];
      names = ["niri"];
    };

  waylandDesktopManager = config:
    anyEnabled {
      attrset = config;
      basePath = [
        "services"
        "desktopManager"
      ];
      names = ["cosmic"];
    };

  waylandDisplayManager = config: let
    attrset = config;
    basePath = [
      "services"
      "displayManager"
    ];
  in
    allEnabled {
      inherit attrset basePath;
      names = [
        "gdm"
        [
          "gdm"
          "wayland"
        ]
      ];
    }
    || allEnabled {
      inherit attrset basePath;
      names = [
        "cosmic-greeter"
        [
          "cosmic-greeter"
          "wayland"
        ]
      ];
    }
    || allEnabled {
      inherit attrset basePath;
      names = [
        "sddm"
        [
          "sddm"
          "wayland"
        ]
      ];
    };

  waylandDefinedInterface = interface:
    ((interface.displayProtocol or null) == "wayland")
    || (interface.desktopEnvironment or null) == "cosmic"
    || (elem (interface.windowManager or null) [
      "sway"
      "hyprland"
      "river"
      "niri"
    ]);

  /**
  Check if Wayland is active via any supported mechanism.

  Inspects window managers, desktop managers, display managers, and an
  optional `interface` attrset for explicit Wayland declarations.

  # Input

  >`config`
  : system configuration attrset; validated as attrset

  >`interface`
  : optional interface declaration attrset; validated as attrset, defaults to `{}`

  # Decisions

  - Both `config` and `interface` are validated via `validate`.
  - Checks four independent conditions in order, returning `true` on first match:
    1. `waylandWindowManager`: known window managers under `wayland.windowManager.*` or `programs.niri`
    2. `waylandDesktopManager`: `services.desktopManager.cosmic`
    3. `waylandDisplayManager`: display managers with `enable = true` and `wayland = true` (gdm, cosmic-greeter, sddm)
    4. `waylandDefinedInterface`: explicit `displayProtocol = "wayland"`, `desktopEnvironment = "cosmic"`, or known window manager name in `interface`
  - The `interface` parameter allows callers to declare Wayland usage without
    a full configuration tree.

  # Output

  >`bool`
  : `true` if any Wayland indicator is present, `false` otherwise

  # Caveats

  - The window manager list is fixed; new managers require updating this module.
  - `waylandDisplayManager` requires both `enable` and `wayland` to be `true`.
  - `interface.windowManager` matches exact names; `"hyprland"` matches but
    `"hyprland-dev"` would not.

  # Dependencies

  - `attrsets.predicates` - anyEnabled, allEnabled
  - `lists.predicates`    - elem
  - `types.predicates`    - isAttrs

  # Type
  ```nix
  waylandEnabled :: { config :: AttrSet, interface :: AttrSet? } -> bool
  ```
  */
  waylandEnabled = {
    config,
    interface ? {},
  }: let
    fnName = "waylandEnabled";
    cfg = checkArg {
      inherit fnName;
      argName = "config";
      predicate = isAttrs;
      desired = "an attribute set";
      outcome = config;
    };
    ifc = checkArg {
      inherit fnName;
      argName = "interface";
      predicate = isAttrs;
      desired = "an attribute set";
      outcome = interface;
    };
  in
    waylandWindowManager cfg
    || waylandDesktopManager cfg
    || waylandDisplayManager cfg
    || waylandDefinedInterface ifc;
in
  meta.exports.local
  // {
    __docs = meta.doc;
    __rootAliases = meta.exports.alias;
    __tests = let
      inherit (__.debug.assertions) mkTest mkThrows;
      inherit (__.debug.runners) runTests;
    in
      runTests {
        isTyped = {
          detectsTypeField = mkTest {
            desired = true;
            command = ''isTyped { _type = "option"; }'';
            outcome = isTyped {_type = "option";};
          };
          rejectsAttrsWithoutType = mkTest {
            desired = false;
            command = ''isTyped { foo = "bar"; }'';
            outcome = isTyped {foo = "bar";};
          };
          rejectsEmptyAttrs = mkTest {
            desired = false;
            command = "isTyped {}";
            outcome = isTyped {};
          };
          rejectsString = mkTest {
            desired = false;
            command = ''isTyped "foo"'';
            outcome = isTyped "foo";
          };
          rejectsNull = mkTest {
            desired = false;
            command = "isTyped null";
            outcome = isTyped null;
          };
          typeNullDoesNotCount = mkTest {
            desired = false;
            command = "isTyped { _type = null; }";
            outcome = isTyped {_type = null;};
          };
        };

        anyEnabled = {
          detectsEnabledViaEnable = mkTest {
            desired = true;
            command = ''anyEnabled { attrset = { services.nginx.enable = true; }; basePath = ["services"]; names = ["nginx" "apache"]; }'';
            outcome = anyEnabled {
              attrset = {
                services.nginx.enable = true;
                services.apache.enable = false;
              };
              basePath = ["services"];
              names = [
                "nginx"
                "apache"
              ];
            };
          };

          detectsEnabledViaDirectBool = mkTest {
            desired = true;
            command = ''anyEnabled { attrset = { services.displayManager.gdm.wayland = true; }; basePath = ["services" "displayManager"]; names = [["gdm" "wayland"]]; }'';
            outcome = anyEnabled {
              attrset = {
                services.displayManager.gdm.wayland = true;
              };
              basePath = [
                "services"
                "displayManager"
              ];
              names = [
                [
                  "gdm"
                  "wayland"
                ]
              ];
            };
          };

          returnsFalseWhenNoneEnabled = mkTest {
            desired = false;
            command = ''anyEnabled { attrset = { services.nginx.enable = false; services.apache.enable = false; }; basePath = ["services"]; names = ["nginx" "apache"]; }'';
            outcome = anyEnabled {
              attrset = {
                services.nginx.enable = false;
                services.apache.enable = false;
              };
              basePath = ["services"];
              names = [
                "nginx"
                "apache"
              ];
            };
          };

          returnsFalseForEmptyAttrset = mkTest {
            desired = false;
            command = ''anyEnabled { attrset = {}; basePath = ["services"]; names = ["nginx"]; }'';
            outcome = anyEnabled {
              attrset = {};
              basePath = ["services"];
              names = ["nginx"];
            };
          };

          handlesEmptyNames = mkThrows (anyEnabled {
            attrset = {};
            basePath = ["services"];
            names = [];
          });

          rejectsInvalidAttrset = mkThrows (anyEnabled {
            attrset = "nope";
            basePath = ["services"];
            names = ["nginx"];
          });
        };

        allEnabled = {
          detectsAllEnabledViaEnable = mkTest {
            desired = true;
            command = ''allEnabled { attrset = { services.nginx.enable = true; services.postgresql.enable = true; }; basePath = ["services"]; names = ["nginx" "postgresql"]; }'';
            outcome = allEnabled {
              attrset = {
                services.nginx.enable = true;
                services.postgresql.enable = true;
              };
              basePath = ["services"];
              names = [
                "nginx"
                "postgresql"
              ];
            };
          };

          detectsOneDisabled = mkTest {
            desired = false;
            command = ''allEnabled { attrset = { services.nginx.enable = true; services.postgresql.enable = false; }; basePath = ["services"]; names = ["nginx" "postgresql"]; }'';
            outcome = allEnabled {
              attrset = {
                services.nginx.enable = true;
                services.postgresql.enable = false;
              };
              basePath = ["services"];
              names = [
                "nginx"
                "postgresql"
              ];
            };
          };

          handlesNestedPathsMixed = mkTest {
            desired = true;
            command = ''allEnabled { attrset = { services.displayManager.gdm.enable = true; services.displayManager.gdm.wayland = true; }; basePath = ["services" "displayManager"]; names = ["gdm" ["gdm" "wayland"]]; }'';
            outcome = allEnabled {
              attrset = {
                services.displayManager.gdm.enable = true;
                services.displayManager.gdm.wayland = true;
              };
              basePath = [
                "services"
                "displayManager"
              ];
              names = [
                "gdm"
                [
                  "gdm"
                  "wayland"
                ]
              ];
            };
          };

          detectsDirectFalse = mkTest {
            desired = false;
            command = ''allEnabled { attrset = { services.displayManager.sddm.enable = true; services.displayManager.sddm.wayland = false; }; basePath = ["services" "displayManager"]; names = ["sddm" ["sddm" "wayland"]]; }'';
            outcome = allEnabled {
              attrset = {
                services.displayManager.sddm.enable = true;
                services.displayManager.sddm.wayland = false;
              };
              basePath = [
                "services"
                "displayManager"
              ];
              names = [
                "sddm"
                [
                  "sddm"
                  "wayland"
                ]
              ];
            };
          };

          rejectsInvalidAttrset = mkThrows (allEnabled {
            attrset = "nope";
            basePath = ["services"];
            names = ["nginx"];
          });
        };

        waylandEnabled = {
          detectsHyprland = mkTest {
            desired = true;
            command = "waylandEnabled { config = { wayland.windowManager.hyprland.enable = true; }; }";
            outcome = waylandEnabled {
              config = {
                wayland.windowManager.hyprland.enable = true;
              };
            };
          };
          detectsSway = mkTest {
            desired = true;
            command = "waylandEnabled { config = { wayland.windowManager.sway.enable = true; }; }";
            outcome = waylandEnabled {
              config = {
                wayland.windowManager.sway.enable = true;
              };
            };
          };
          detectsNiri = mkTest {
            desired = true;
            command = "waylandEnabled { config = { programs.niri.enable = true; }; }";
            outcome = waylandEnabled {
              config = {
                programs.niri.enable = true;
              };
            };
          };
          detectsGdmWayland = mkTest {
            desired = true;
            command = "waylandEnabled { config = { services.displayManager.gdm.enable = true; services.displayManager.gdm.wayland = true; }; }";
            outcome = waylandEnabled {
              config = {
                services.displayManager.gdm.enable = true;
                services.displayManager.gdm.wayland = true;
              };
            };
          };
          gdmWithoutWaylandIsFalse = mkTest {
            desired = false;
            command = "waylandEnabled { config = { services.displayManager.gdm.enable = true; }; }";
            outcome = waylandEnabled {
              config = {
                services.displayManager.gdm.enable = true;
              };
            };
          };
          detectsInterfaceDisplayProtocol = mkTest {
            desired = true;
            command = ''waylandEnabled { config = {}; interface = { displayProtocol = "wayland"; }; }'';
            outcome = waylandEnabled {
              config = {};
              interface = {
                displayProtocol = "wayland";
              };
            };
          };
          detectsInterfaceWindowManager = mkTest {
            desired = true;
            command = ''waylandEnabled { config = {}; interface = { windowManager = "hyprland"; }; }'';
            outcome = waylandEnabled {
              config = {};
              interface = {
                windowManager = "hyprland";
              };
            };
          };
          returnsFalseForEmptyConfig = mkTest {
            desired = false;
            command = "waylandEnabled { config = {}; }";
            outcome = waylandEnabled {config = {};};
          };
          rejectsInvalidConfig = mkThrows (waylandEnabled {
            config = "nope";
          });
          rejectsInvalidInterface = mkThrows (waylandEnabled {
            config = {};
            interface = "nope";
          });
        };
      };
  }

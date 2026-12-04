# Report: how `api` flows through the flake

Read-only investigation. Nothing outside this file was modified. No `nix build`
or `nix flake check` was run; `nix flake show` was used once to read the
`templates` output, and only after all static tracing was done.

Excluded from the `api` scan (both exclude patterns matched zero files, because
neither directory exists at the repo root): `review/` and `archive/`. Hits that
live under `*/review/` subdirectories inside tracked trees were _not_ excluded;
they are called out in section 2.

---

## 1. Entry chain

### 1.1 `flake.nix` outputs, in full

```nix
# flake.nix:1-16
{
  description = "dotDots Flake Configuration";

  outputs = {self, ...} @ inputs: let
    nixpkgsTag = "nixPackages";
    lib = import ./. {
      inherit nixpkgsTag inputs self;
      inherit (inputs.${nixpkgsTag}) lib;
    };
  in
    lib.libraries.default.modules.construction.mkFlake
    lib {
      configurations.enable = true;
      utilities.enable = true;
    };
```

One import of the root, one call into `mkFlake`. There is no `api` argument
anywhere in the outputs function.

Note: `flake.nix` is 327 lines. Lines 323-327 are a stray diagnostic expression
sitting after the attrset's closing brace, which makes the file fail to parse
today. That debris is pre-existing and unrelated to this report; flagging it
because it blocks any evaluation you may try while reading this.

```nix
# flake.nix:325-327
}

(lib.inputs.nixpkgs.lib.nixosSystem {system = "x86_64-linux"; modules = [ outputs.nixosModules.default {fileSystems."/" = {device = "/dev/null"; fsType = "ext4";};} ];}).config.system.build.toplevel.drvPath
```

### 1.2 The root `default.nix` that `import ./.` hits, in full

```nix
# default.nix:1-54
{
  stores ? {
    src = ./.;
    lib = ./Libraries/nix;
    api = ./API/nix;
  },
  ...
} @ args: let
  defaults = {
    # TODO:  Is it still being used? Why is this still being used? I'm pretty sure I updated Libraries/sources/inputs.nix so this could be removed.
    inputs = {
      config = {
        allowUnfree = true;
        allowBroken = false;
      };
      core = {
        attrs = "legacyPackages";
        names = ["nixpkgs" "nixpkgs-stable" "nixpkgs-unstable"];
      };
      home = {
        attrs = "packages";
        names = [
          "age"
          "niri-float-sticky"
          "caelestia"
          "catppuccin"
          "codex"
          "buuf-icons"
          "codex-plugins"
          "codex-skills"
          "dank-material-shell"
          "dms-plugin-registry"
          "fresh-editor"
          "helix"
          "hermes-agent"
          "home-manager"
          "llm-agents"
          "noctalia-shell"
          "nvf"
          "plasma"
          "quickshell"
          "treefmt"
          "typix"
          "vscode-insiders"
          "warp-terminal"
          "zen-browser"
        ];
      };
    };
    configurations.enable = true;
    utilities.enable = true;
  };
in
  import stores.lib (args // {defaults = (args.defaults or {}) // defaults;})
```

Two facts that matter for the consumer question:

- `stores.api` is accepted as a formal argument but **never read**. Line 54 is
  the only use of `stores`, and it is `stores.lib`.
- `args.defaults` is shallow-merged under the root's own `defaults`, so the
  root's `defaults.inputs`, `defaults.configurations`, and `defaults.utilities`
  win over a caller's values for those keys.

### 1.3 Construction order

Each item names the file:line that builds it.

| #  | Value                                   | Built at                                                                                        | How                                                                                                                                                                                                                                                                                                                                                                                                        |
| -- | --------------------------------------- | ----------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 1  | `paths` (outer)                         | `Libraries/nix/default.nix:8` (formal arg `paths ? {}`), then `Libraries/nix/default.nix:40-48` | `recursiveUpdate {repo = {src.store = ../../.; lib.default.store = ./.; api.default.store = ../../API/nix;}} paths`                                                                                                                                                                                                                                                                                        |
| 2  | `names`                                 | `Libraries/nix/default.nix:31-38`                                                               | `recursiveUpdate {top = "_"; lib = "lix"; prefix = "."; src = "dots";} (args.names or {})`                                                                                                                                                                                                                                                                                                                 |
| 3  | `lib` (nixpkgs)                         | `Libraries/nix/default.nix:13-25`                                                               | `args.lib` or `inputs.<nixpkgsTag>.lib` or `<nixpkgs/lib>`                                                                                                                                                                                                                                                                                                                                                 |
| 4  | `settings`                              | `Libraries/nix/default.nix:50-57`                                                               | from `allowAliases`/`allowTests`/`collisionStrategy`/exclusions                                                                                                                                                                                                                                                                                                                                            |
| 5  | `_`                                     | `Libraries/nix/_/default.nix:36`                                                                | `_ = self`, the `makeExtensible` self of the scanned library                                                                                                                                                                                                                                                                                                                                               |
| 6  | `_default` / `_defaults`                | `Libraries/nix/_/default.nix:39-40`                                                             | both bound to `defaults`, computed at line 11 as `args // (args.defaults or {})`                                                                                                                                                                                                                                                                                                                           |
| 7  | `_default.paths.repo.api.default.store` | `Libraries/nix/default.nix:45`                                                                  | the literal `../../API/nix` (or a caller's override through `paths`)                                                                                                                                                                                                                                                                                                                                       |
| 8  | `schema`                                | `Libraries/nix/default.nix:69-71`                                                               | `mkSchema {api = init.paths.repo.api.default.store;}`                                                                                                                                                                                                                                                                                                                                                      |
| 9  | `lix` / `libraries.default`             | `Libraries/nix/_/default.nix:57` and `59-62`                                                    | `named = {${names.lib} = default;}` with `names.lib = "lix"`; the eval is `default.sources.packages.mkAll (args // {libraries = {inherit default;} // named;} // named)`, and `mkAll` ends with `src // args // resolved` (`Libraries/nix/sources/packages.nix:808`), so the final eval carries both `lix` and `libraries.default` pointing at the same `default` object, plus `schema`, `paths`, `inputs` |
| 10 | `lib.paths` (final)                     | `Libraries/nix/default.nix:89-97`                                                               | `selected = {inherit host; paths = host.paths or (mkTree {inherit (schema.paths) roots stems;});}` then `recursiveUpdate init ({inherit schema;} // selected)`                                                                                                                                                                                                                                             |
| 11 | `lib.schema`                            | `Libraries/nix/default.nix:97`                                                                  | merged into the eval from item 8; **computed once, at the root**                                                                                                                                                                                                                                                                                                                                           |

```nix
# Libraries/nix/_/default.nix:32-57
      env = let
        extraArgs = {
          inherit safe;
          _ = self;
          inherit self;
          library = names.lib;
          name = names.lib;
          _defaults = defaults;
          _default = defaults;
          src = args.paths.repo.src.store;
          projectPath = args.paths.repo.src.store;
          projectHome = args.paths.repo.src.local;
        };
      in
        args // extraArgs;
...
  named = {${names.lib} = default;};
in
  default.sources.packages.mkAll (
    args
    // {libraries = {inherit default;} // named;}
    // named
  )
```

`_` and `lix` are the _same_ object. Modules also receive the eval-level
`paths`/`settings` through this `env`, which is why `_default.paths` and
`lib.paths` are not the same shape: `_default.paths` is `derived.paths`
(only the `repo` group plus any caller `paths`), while `lib.paths` adds the
`mkTree` projection (`lib.paths.store.*`, `lib.paths.local.*`).

---

## 2. Where `api` is defined and read

### 2.1 Occurrence scan

Command and scope (as requested, minus the two rules that matched nothing):

```sh
grep -rnE '\bapi\b' --include=*.nix . | grep -vE '^\./(review|archive)/'
```

54 files contain at least one hit; 103 hits total. Distribution by file:

| File                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                         | Hits   |
| ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | ------ |
| `Libraries/nix/schema/construction.nix`                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      | 14     |
| `API/nix/hosts/review/Preci/modules/configuration.nix`                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                       | 7      |
| `Tests/nix/schema/packages.nix`                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                              | 5      |
| `Tests/nix/path-variables.nix`                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                               | 5      |
| `Modules/nix/home/interface/wallpaper/variety/outputs/default.nix`                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                           | 3      |
| `Modules/nix/{home,global}/ai/review/memory/hindsight/packages/default.nix`                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  | 3 each |
| `Libraries/nix/modules/home/paths.nix`                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                       | 3      |
| `Libraries/nix/default.nix`, `Libraries/nix/filesystem/construction.nix`                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                     | 2 each |
| `Modules/nix/home/editor/{zed,nvim}/{settings,language}.nix`                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                 | 2 each |
| `Modules/nix/home/ai/review/{runtime,default}.nix`, `Modules/nix/home/ai/agents/pi/default.nix`, `Modules/nix/global/ai/default.nix`, `API/nix/users/craole/config/programs/zed/{settings,language}.nix`, `API/nix/shells/ai/default.nix`, `API/nix/hosts/review/Preci/default.nix`                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          | 2 each |
| one each: `default.nix`, `Libraries/nix/tools/data/default.nix`, `Templates/nix/documentation/flake.nix`, `Templates/nix/ai/openclaw/config/modules/openclaw/secrets.nix`, `Libraries/nix/filesystem/resolution.nix`, `Libraries/nix/tools/data/editor/version-control.nix`, `Libraries/nix/tools/data/default.nix`, `API/nix/paths/default.nix`, `API/nix/users/craole/config/programs/atuin/settings.nix`, `Modules/nix/home/shells/tools/atuin.nix`, `Modules/nix/home/ai/review/{context/headroom,agents/ollama,presets/hermes/*.nix}`, `Modules/nix/global/ai/{presets/hermes/*.nix,context/headroom,agents/ollama,memory/hindsight/environment}`, `Modules/nix/home/interface/review/darkman/default.nix`, `Modules/nix/home/interface/default-applications.nix`, `Modules/nix/home/ai/review/memory/hindsight/environment/default.nix`, `API/nix/hosts/review/Preci/tests/default.nix`, `API/nix/hosts/review/Preci/modules/review/configuration.nix` |        |

Many hits are unrelated to this trace: `ports.api` on hindsight hosts,
`api = 8888`, `api = "openai-completions"`, `anthropic.api_url`, `api.placeholders`
(variety wallpaper), `cfgApi = paths.api.users.local`, and `**README.md`-style
lint URLs. Those are excluded below.

### 2.2 Plumbing hits, classified

| file:line                                           | Read                                                                                                                                                                                         | Role                                                                                                                            |
| --------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------- |
| `default.nix:5`                                     | `api = ./API/nix;`                                                                                                                                                                           | **DEFINES a default** for `stores.api`, never read (see 1.2)                                                                    |
| `Libraries/nix/default.nix:45`                      | `api.default.store = ../../API/nix;`                                                                                                                                                         | **DEFINES a default** for `paths.repo.api.default.store`; overridable by a caller's `paths`                                     |
| `Libraries/nix/default.nix:70`                      | `api = init.paths.repo.api.default.store;`                                                                                                                                                   | **READS** the above and passes it on                                                                                            |
| `Libraries/nix/schema/construction.nix:94`          | `mkSchema = {api ? _defaults.paths.repo.api.default.store, ...}: let`                                                                                                                        | **DEFINES a default**                                                                                                           |
| `Libraries/nix/schema/construction.nix:96-104`      | `api' = if isPathLike api then (importAttrs {path = api; exclude = ["ai"];}).value // optionalAttrs (pathExists (api + "/ai/default.nix")) {ai = import (api + "/ai");} else pathAttrs api;` | **READS** `api`; branches on path vs attrset                                                                                    |
| `Libraries/nix/schema/construction.nix:107-109`     | `identities = name: fallback: if isPathLike api then importIdentities (api + "/${name}") else mapAttrs (_name: record: merge {} record) fallback;`                                           | **READS** `api`; this is the only place hosts/users actually get loaded                                                         |
| `Libraries/nix/schema/construction.nix:117-118`     | `users = identities "users" (api'.users or {}); hosts = identities "hosts" (api'.hosts or {});`                                                                                              | **READS** `api'` and passes it on                                                                                               |
| `Libraries/nix/tools/data/default.nix:19`           | `schema = mkSchema {api = paths.repo.api.default.store;};`                                                                                                                                   | second `mkSchema`; **READS** the module-arg `paths` (same resolved value as `_default.paths`)                                   |
| `Libraries/nix/modules/construction.nix:302`        | `inherit (mkSchema {}) hosts;`                                                                                                                                                               | third `mkSchema`, called with **no** arguments; hosts for `mkConfigurations` come from the literal default                      |
| `Libraries/nix/filesystem/resolution.nix:110`       | `host ? _defaults.schema.hosts.default or {},`                                                                                                                                               | READ of `_defaults.schema` (which does not exist; see 3.2), inside `getFlake`; `getFlake` has no callers in the tree            |
| `Modules/nix/global/shared/checks/default.nix:14`   | `hosts = filterAttrs (_: host: host.system == system) schema.hosts;`                                                                                                                         | **READS** `schema.hosts`, where `schema` is the module-arg, i.e. the root `lib.schema`                                          |
| `Tests/nix/schema/packages.nix:73,75,581,611`       | `lix.schema.construction.mkSchema {inherit api;}`                                                                                                                                            | READ/pass with an **attrset** `api` defined at `Tests/nix/schema/packages.nix:52-72`; the existing proof that attrset apis work |
| `Tests/nix/path-variables.nix:8-12`                 | `roots = api.roots // {home = "/home/fixture";};` / `core = tree api.stems;`                                                                                                                 | READ of an attrset `api` supplied by that test                                                                                  |
| `API/nix/paths/default.nix:62`                      | `api = let base = ["API"]; ...`                                                                                                                                                              | **DEFINES** the `stems.repo.api` subtree of the API's path data                                                                 |
| `Libraries/nix/filesystem/construction.nix:221,231` | `tree.repo.api.default.store` / `api.hosts` in doc comments                                                                                                                                  | documentation only                                                                                                              |

### 2.3 `paths.repo.api.*`: where it is defined and what it resolves to

Two distinct things share the name:

```nix
# Libraries/nix/default.nix:40-48
      paths =
        recursiveUpdate {
          repo = {
            src.store = ../../.;
            lib.default.store = ./.;
            api.default.store = ../../API/nix;
          };
        }
        paths;
```

`Libraries/nix/default.nix` sits at `Libraries/nix/`, so `../../API/nix` is
`<repo>/API/nix`. That is the path `mkSchema` consumes.

The second is the API's _path data_ (roots and stems), read from the api tree by
`mkSchema` and re-shaped by `mkTree`:

```nix
# Libraries/nix/schema/construction.nix:114-121
        global = api'.global or {};
        paths = api'.paths or (api'.global.paths or {});
        shells = api'.shells or {};
        users = identities "users" (api'.users or {});
        hosts = identities "hosts" (api'.hosts or {});
      };

      inherit (raw) paths;
```

```nix
# API/nix/paths/default.nix:62-78
      api = let
        base = ["API"];
        default = base ++ ["nix"];
      in {
        inherit base default;
        nix = default;
        rs = base ++ ["rust"];
        py = base ++ ["python"];
        sh = base ++ ["bash"];
        zig = base ++ ["zig"];
        global = default ++ ["global"];
        hosts = default ++ ["hosts"];
        users = default ++ ["users"];
        paths = default ++ ["paths"];
        shells = default ++ ["shells"];
        options = default ++ ["options"];
      };
```

After `mkTree` (`Libraries/nix/filesystem/construction.nix:212+`), `roots.repo = ""`
stays (from `API/nix/paths/default.nix:33-38`) so every leaf resolves under the
repo root. Note the `repo` group is documented as store-backed by default
(`Libraries/nix/filesystem/construction.nix:238-241`), which is what makes
`lib.paths.store.mod.core`, used at `Libraries/nix/modules/construction.nix:126`,
resolve to `<repo>/Modules/nix/core`.

### 2.4 `mkSchema` and its callers

Signature and default:

```nix
# Libraries/nix/schema/construction.nix:86-119 (excerpt)
  /**
  Enrich each declared host and user from the API.

  Host and user identity records are atomic at their named `default.nix`.
  Nested directories below a host/user belong to that identity but must not
  replace its profile data. Other API domains may remain recursively shaped.
  No active host is inferred here.
  */
  mkSchema = {api ? _defaults.paths.repo.api.default.store, ...}: let
    # AI catalogs contain functions and lists, rather than identity records.
    api' =
      if isPathLike api
      then
        (importAttrs {
          path = api;
          exclude = ["ai"];
        }).value
        // optionalAttrs (pathExists (api + "/ai/default.nix")) {ai = import (api + "/ai");}
      else pathAttrs api;

    identities = name: fallback:
      if isPathLike api
      then importIdentities (api + "/${name}")
      else mapAttrs (_name: record: merge {} record) fallback;

    raw =
      api'
      // {
        global = api'.global or {};
        paths = api'.paths or (api'.global.paths or {});
        shells = api'.shells or {};
        users = identities "users" (api'.users or {});
        hosts = identities "hosts" (api'.hosts or {});
      };
```

Every caller, with arguments:

| Caller                                                    | Arguments                                                                           | Source of hosts/users |
| --------------------------------------------------------- | ----------------------------------------------------------------------------------- | --------------------- |
| `Libraries/nix/default.nix:69-71`                         | `{api = init.paths.repo.api.default.store;}`                                        | this repo's `API/nix` |
| `Libraries/nix/tools/data/default.nix:19`                 | `{api = paths.repo.api.default.store;}`                                             | this repo's `API/nix` |
| `Libraries/nix/modules/construction.nix:302`              | `{}` (default)                                                                      | this repo's `API/nix` |
| `API/nix/users/craole/ai/default.nix:12,14`               | `{}` (default)                                                                      | this repo's `API/nix` |
| `Modules/nix/home/ai/agents/hermes/default.nix:46`        | `{}`                                                                                | this repo's `API/nix` |
| `Modules/nix/home/ai/agents/hermes/shared/default.nix:22` | `{}`                                                                                | this repo's `API/nix` |
| `Modules/nix/home/ai/agents/codex/rules/default.nix:7`    | `{}`                                                                                | this repo's `API/nix` |
| `Modules/nix/home/ai/agents/codex/skills/default.nix:13`  | `{}`                                                                                | this repo's `API/nix` |
| `Modules/nix/home/ai/agents/shared/default.nix:23`        | `{}`                                                                                | this repo's `API/nix` |
| `Tests/nix/hermes/default.nix:90,341`                     | `{}`                                                                                | this repo's `API/nix` |
| `Tests/nix/ai-shared/default.nix:8`                       | `{}`                                                                                | this repo's `API/nix` |
| `Tests/nix/schema/packages.nix:73`                        | `{inherit api;}` where `api` is a local attrset                                     | **supplier-provided** |
| `Tests/nix/schema/packages.nix:75-77`                     | `{api = lib.recursiveUpdate api {hosts.demo.packages.browser.primary = "brave";};}` | **supplier-provided** |
| `Tests/nix/schema/packages.nix:581-597`                   | `{api = lib.recursiveUpdate api {...};}`                                            | **supplier-provided** |
| `Tests/nix/schema/packages.nix:611-625`                   | `{api = lib.recursiveUpdate api {...};}`                                            | **supplier-provided** |

The identity loader behind `identities`:

```nix
# Libraries/nix/schema/construction.nix:53-84 (excerpt)
  importIdentities = dir: let
    entries = readDir dir;

    domainDefault =
      if entries ? "default.nix"
      then import (dir + "/default.nix")
      else {};

    childNames =
      builtins.filter (
        name:
          entries.${name} == "directory" && !(builtins.elem name foldersToExclude)
      )
      (attrNames entries);

    isIdentity = name: let
      default = dir + "/${name}/default.nix";
    in
      pathExists default && isAttrs (import default);
  in
    listToAttrs (
      map (
        name: {
          inherit name;
          value =
            if isIdentity name
            then merge domainDefault (import (dir + "/${name}"))
            else domainDefault;
        }
      )
      childNames
    );
```

`API/nix/hosts/default.nix` and `API/nix/users/default.nix` are doc-comment-only
files ending in `{}` (`API/nix/hosts/default.nix:146`, `API/nix/users/default.nix:1`),
so `domainDefault` is `{}` and no structural defaults are inherited from them.
The `required = [...]` list inside that comments block is documentation, not code.

---

## 3. Is `api` global or threaded?

### 3.1 Computed once at the root

```nix
# Libraries/nix/default.nix:62-71
  defined = let
    _ = init.libraries.default;
    inherit (_.attrsets.aggregation) recursiveUpdate;
    # inherit (_.attrsets.construction) optionalAttrs;
    inherit (_.filesystem.construction) mkTree;
    inherit (_.schema.construction) mkSchema;

    schema = mkSchema {
      api = init.paths.repo.api.default.store;
    };
```

`lib.schema` is computed exactly once, at the root, because `Libraries/nix/default.nix`
is the single entry `import ./.` reaches. Nothing recomputes it.

### 3.2 Every place hosts/users come from

| Site                                              | How                                                                          | Could it see a different `api`?                                                                                                                                                                                                        |
| ------------------------------------------------- | ---------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `Libraries/nix/default.nix:69-71`                 | `mkSchema {api = init.paths.repo.api.default.store;}` producing `lib.schema` | Yes, if the caller overrides `paths.repo.api.default.store` on the root call                                                                                                                                                           |
| `Libraries/nix/tools/data/default.nix:19`         | `mkSchema {api = paths.repo.api.default.store;}`                             | Yes, same override; this module's `paths` comes from `env`                                                                                                                                                                             |
| `Libraries/nix/modules/construction.nix:302`      | `inherit (mkSchema {}) hosts;`                                               | Only by changing the default at `Libraries/nix/schema/construction.nix:94` or by changing `_default.paths.repo.api.default.store`; `mkConfigurations` accepts no `api`, `schema`, or even `hosts` argument                             |
| `Libraries/nix/modules/construction.nix:412`      | `hosts ? schema.hosts or {},`                                                | Receives `lib.schema` through `passthru` in practice (see 5.1), so it inherits the root api; `_default.schema` is `null` because `schema` is merged after `_/default.nix` runs, so the `or {}` fallback is dead code in the flake path |
| `Modules/nix/global/shared/checks/default.nix:14` | `filterAttrs (_: host: host.system == system) schema.hosts;`                 | Same as above, via the module-arg `schema` = `lib.schema`                                                                                                                                                                              |
| `Libraries/nix/filesystem/resolution.nix:110`     | `host ? _defaults.schema.hosts.default or {},`                               | Dead: `_defaults.schema` does not exist, and `getFlake` has no callers                                                                                                                                                                 |

The divergence worth noting: `checks` (in `utilities`) reads the root
`lib.schema`, while `mkConfigurations` re-derives hosts through `mkSchema {}`
on line 302. Those two currently agree only because both resolve to the same
hard-coded `../../API/nix`. Anything that changes one without the other splits
`checks` from `nixosConfigurations`.

### 3.3 `paths.repo.src.store` and where `hostArgs` gets its data

```nix
# Libraries/nix/default.nix:42-44
          repo = {
            src.store = ../../.;
```

That is `<repo>/default.nix`, the file quoted in full at 1.2. `mkConfigurations`
imports it per host:

```nix
# Libraries/nix/modules/construction.nix:99-120
  mkHostArgs = {
    inputs,
    paths,
    top,
    passthru,
  }: host: let
    hostArgs = import paths.repo.src.store (
      passthru // {inherit host top;} // host
    );
    toolkit = mkToolkit {
      inherit inputs host;
      inherit (hostArgs) pkgs;
    };
    specialArgs = mergeSafe [
      (removeAttrs hostArgs ["config" "lib" name "name" "options" "pkgs"])
      {
        inherit toolkit;
        ${name} = _ // {inherit toolkit;};
      }
    ];
  in
    hostArgs // {inherit hostArgs specialArgs toolkit;};
```

```nix
# Libraries/nix/modules/construction.nix:262-265
    mkArgs = host: let
      hostArgs = import paths.repo.src.store (
        passthru // {inherit host top;} // host
      );
```

```nix
# Libraries/nix/modules/construction.nix:188-195
      hostArgs =
        mkHostArgs {
          inherit inputs;
          inherit (args) paths;
          top = _default.names.top or "_";
          passthru = args;
        }
        host;
```

Where the data comes from:

- `host`: the host record being built. Note `// host` is last, so any key the
  host record itself declares (for example `paths`, or `schema`, or `inputs`)
  **overrides** the corresponding outer value for that evaluation. This is the
  only per-host override channel that exists, and it is not documented anywhere.
- `schema`: inherited through `passthru` (the outer `lib`), so it is the root
  schema. It is then recomputed anyway, because the root `default.nix` always
  builds `schema` at line 69 with the same api. A host record carrying its own
  `schema` would replace the inherited one, and that one would win.
- `paths`: inherited through `passthru` and then potentially replaced, because
  the root does `recursiveUpdate init ({inherit schema;} // selected)` with
  `selected.paths = host.paths or (mkTree ...)`. A host with its own `paths`
  wins for that host's `hostArgs`.
- `users`: never passed. Always re-derived from the api by the root's
  `mkSchema` call, using the same `api` path as the outer evaluation.

So the per-host import re-derives hosts and users from **this repo's api**, while
allowing the host to override `paths` (and, incidentally, `schema`/`inputs`)
for its own subtree.

---

## 4. Can the root be re-invoked with another api?

### 4.1 The root's argument set

```nix
# default.nix:1-10
{
  stores ? {
    src = ./.;
    lib = ./Libraries/nix;
    api = ./API/nix;
  },
  ...
} @ args: let
```

There is no top-level `api` formal argument, no `schema` formal argument, and no
`hosts` formal argument. The named defaults are:

- `stores` (with `src`, `lib`, `api`) at `default.nix:2-6`
- `defaults` at `default.nix:9` (a literal, not a formal default; read as `args.defaults`)

Everything else arrives through `...` and lands in `args`, which is forwarded
wholesale at `default.nix:54`. `Libraries/nix/default.nix` then has its own
formal set:

```nix
# Libraries/nix/default.nix:1-11
{
  collisionStrategy ? "warn",
  excludedDirs ? [],
  excludedFiles ? [],
  excludedPatterns ? [],
  allowAliases ? false,
  allowTests ? false,
  paths ? {},
  host ? {},
  ...
} @ args: let
```

The channel that works: `paths` at `Libraries/nix/default.nix:8`, deep-merged at
line 40-48. So `import ./. { paths.repo.api.default.store = <yours>; }` changes
the api. `import ./. { api = ...; }` does nothing: `args.api` is never read.

```sh
# works (paths deep-merge, caller's leaf wins)
import ./. { paths.repo.api.default.store = ./my-api; }

# silent no-op
import ./. { api = ./my-api; }

# silent no-op
import ./. { stores.api = ./my-api; }
```

### 4.2 What changes on a second invocation

With `paths.repo.api.default.store = <other>` supplied:

Changes:

- `schema` at `Libraries/nix/default.nix:69-71`, hence hosts, users, global,
  shells, ai, and the API path data.
- `lib.paths` at `Libraries/nix/default.nix:89-97`, since `selected.paths =
  mkTree {inherit (schema.paths) roots stems;}` now builds from the other api's
  roots/stems.
- Everything downstream of `lib.paths` when no host is set: `mod.global.store`,
  `kit.default.store`, `repo.src.store` (if the other api declares
  `stems.repo.src`).
- `mkConfigurations`' `mkSchema {}` at line 302, because `_defaults.paths.repo.api.default.store`
  resolves through the caller's `paths` override.

Stays pinned regardless:

- `paths.repo.src.store` at `Libraries/nix/default.nix:43` is `../../.`. If the
  other api declares `stems.repo.src`, the mkTree wins only when _no host is
  selected_; `mkHostArgs` still imports `paths.repo.src.store` (line 105/263),
  and `paths` there is `args.paths` (the full `lib.paths`) so it does pick up the
  tree. The hard-coded value survives only if the other api leaves `repo.src`
  undeclared, in which case recursion lands back on this repo.
- `paths.repo.lib.default.store` at `Libraries/nix/default.nix:44` (`./.`, i.e.
  `Libraries/nix`) and the scan of it at `Libraries/nix/_/default.nix:52`
  (`resolved = scan paths.repo.lib.default.store [];`). The library is always
  this repo's. Overridable in principle via `paths.repo.lib.default.store`.
- `stores.lib` at `default.nix:54`, the whole `defaults` block at `default.nix:9-52`
  (its `inputs`, `configurations.enable`, `utilities.enable` win over a caller's
  `defaults`).
- `defaults.inputs.home.names` (`default.nix:20-47`), which hard-codes the
  flake-input names per home module.
- The module trees themselves: `args.paths.store.mod.core/core/home`
  (`Libraries/nix/modules/construction.nix:126`), `classified.core ++ [core]`
  (line 209), `[home]` (line 226), `host.imports or []` (line 346),
  `paths.repo.mod.default.store` (line 347), `paths.repo.mod.global.store`
  (line 437), `paths.repo.kit.default.store` (line 487).
- Input modules hard-coded by name: `Libraries/nix/sources/modules.nix:70-110`
  (`age`, `catppuccin`, `chaotic`, `dux-*`, `home-manager`, `llmhop`, `niri`,
  `stylix`) and `Libraries/nix/sources/modules.nix:128-140` (`dms-shell`,
  `dsearch`, `dank-calendar`, `dux-files`, `dux-plugins`, `niri`, `hermes-agent`,
  `noctalia-shell`, `caelestia`, `catppuccin`). A consumer must supply those
  inputs under those exact names or the `or {}` fallbacks silently drop them.
- `Libraries/nix/tools/data/default.nix:19` recomputes a second schema from the
  same api path, so it follows the override automatically.
- The API globals themselves: `API/nix/global/default.nix:1-7` sets
  `repo.url = "https://github.com/craole-cc/dotDots.git"`, consumed wherever
  `global.repo` is read.

Every hard-coded dependency on this repo's `api/` directory, in one list:

| # | Location                                    | What is pinned                                                                                                             |
| - | ------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------- |
| 1 | `default.nix:5`                             | `stores.api = ./API/nix` (unused)                                                                                          |
| 2 | `Libraries/nix/default.nix:45`              | `api.default.store = ../../API/nix`                                                                                        |
| 3 | `Libraries/nix/schema/construction.nix:94`  | `api ? _defaults.paths.repo.api.default.store`                                                                             |
| 4 | `Libraries/nix/schema/construction.nix:103` | `pathExists (api + "/ai/default.nix")` and `import (api + "/ai")`, so an attrset api cannot carry `ai` as an attrset value |

Items 2 and 3 are overridable through `paths`. Item 4 is a structural constraint
(see section 7).

---

## 5. mkFlake and consumers

### 5.1 `mkFlake`

```nix
# Libraries/nix/modules/construction.nix:122-233 (excerpt)
  mkFlake = args: opts: let
    context = "mkFlake";

    inherit (args) inputs;
    inherit (args.paths.store.mod) core home;

    groups = let
      cfg = optionalAttrs (opts != null) opts;
      builders = {
        configurations = mkConfigurations;
        utilities = mkUtilities;
        # modules = mkModules;
      };
      mkGroup = group: let
        enableAttr = "enable" + toPascal group;
        overrides = cfg.${group} or {};
        enable = overrides.enable or cfg.${enableAttr} or (_default.${group}.enable or true);
        defined = overrides // {inherit enable;};
        derived = args // {inherit mkCoreConfiguration;} // removeAttrs defined ["enable"];
        resolved = optionalAttrs enable (builders.${group} derived);
      in {inherit enable defined derived resolved;};
    in
      mapAttrs (name: _: mkGroup name) builders;

    flake = let
      self = args.inputs.self or args.self;
    in
      mergeSafe [
        (removeAttrs (args.flake or {}) ["inputs"])
        (mapAttrs (_: group: group.defined // group.resolved) groups)
        {
          inherit inputs;
          revision = self.rev or self.dirtyRev or "unknown";
          modified = self.lastModified or 0;
          outputs = attrNames (mergeDisjoint {inherit context sets;});
        }
      ];
```

Reads from args: `inputs`, `paths.store.mod`. Reads from `_default`: `names.top`,
`names.lib`, `${group}.enable` (`configurations.enable` / `utilities.enable`),
`groups` builder set. Everything else in `opts` (`configurations.<anything>`,
`utilities.<anything>`) is forwarded verbatim to the builder through `derived`.
`mkFlake` itself takes no `api`.

### 5.2 `mkConfigurations`

```nix
# Libraries/nix/modules/construction.nix:249-254
  mkConfigurations = {
    inputs, # TODO: Maybe this is in defaults as well, check.
    paths ? _default.paths,
    top ? _default.names.top or "_",
    ...
  } @ passthru: let
```

From args: `inputs` (required, no default), `paths`, `top`, all of `passthru`
including `schema`. From `_default`: the `paths` and `names.top` fallbacks.
Never reads `api`, `schema`, or `hosts` from `_default` for its host list: line
302 is `mkSchema {}`, i.e. the literal default api.

End of the function, showing the three output attrs:

```nix
# Libraries/nix/modules/construction.nix:382-408
  in
    optionalAttrs (types.nixos != {}) {
      nixosConfigurations =
        mapAttrs (
          name: sys:
            mkSystem (
              sys
              // {
                modules =
                  (sys.modules or [])
                  ++ (optional (name == "default") {
                    fileSystems."/" = {
                      device = "/dev/null";
                      fsType = "ext4";
                    };
                  });
              }
            )
        )
        types.nixos;
    }
    // optionalAttrs (types.darwin != {}) {
      darwinConfigurations = mapAttrs (_: mkSystem) types.darwin;
    }
    // optionalAttrs (wireHome && types.home != {}) {
      homeConfigurations = mapAttrs mkManager types.home;
    };
```

### 5.3 `mkUtilities`

```nix
# Libraries/nix/modules/construction.nix:410-416
  mkUtilities = {
    inputs ? {},
    hosts ? schema.hosts or {},
    paths ? _default.paths or {},
    schema ? _default.schema or {},
    ...
  } @ passthru: let
```

From args: `inputs`, `hosts`, `paths`, `schema`, plus `passthru` (the whole outer
lib). From `_default`: the `paths` and `schema` fallbacks. `hosts ? schema.hosts or {}`
reads the _sibling formal argument_ `schema`, which in the flake path is
`lib.schema` from `passthru`; `_default.schema` is `null`, so the `or {}`
fallback never fires. That makes `devShells` and the `templates` attr come from
the root schema, unlike `mkConfigurations`.

Utilities output, showing the fixed and derived attrs:

```nix
# Libraries/nix/modules/construction.nix:485-505
  in
    {
      templates = import paths.repo.kit.default.store;
    }
    // genAttrs
    (attrNames representative)
    (
      name:
        if name == "devShells"
        then genAttrs all hostShells
        else
          mapAttrs (_: outputs: outputs.${name}) (
            genAttrs all (
              system:
                fn {
                  inherit system;
                  pkgs = pkgsFor system;
                }
            )
          )
    );
```

`fn` imports `paths.repo.mod.global.store` (line 437), passing `host` and
`inherit (host) paths` when the host is non-null.

### 5.4 The module entry points

```nix
# Modules/nix/default.nix:1
{imports = [./core];}
```

```nix
# Modules/nix/global/default.nix:1-20 (excerpt)
{
  lix,
  pkgs,
  ...
} @ passthru: let
  inherit (lix.attrsets.access) attrValues;
  inherit (lix.attrsets.aggregation) recursiveUpdate;
  inherit (lix.attrsets.transformation) mapAttrs;
  inherit (lix.filesystem.traversal) importAllNamed;
  inherit (lix.lists.aggregation) concatMap foldl';
  inherit (lix.lists.transformation) reverseList;
  inherit (pkgs) mkShell;

  args = recursiveUpdate passthru (import ./shared passthru);

  shells = let
    dir = ./.;
    exclude = ["shared" "fmt" "ai"];
  in
    (importAllNamed {inherit args dir exclude;}).value;
```

```nix
# Modules/nix/global/default.nix:91-94
in {
  inherit (args) apps formatter checks;
  inherit devShells;
}
```

`Modules/nix/default.nix` re-exports only `./core`; the `home` and `global`
trees are reached via `args.paths.store.mod.home` and `.global`
(`Libraries/nix/modules/construction.nix:126`, `:209`, `:226`, `:437`). Note the
import at line 209 is `classified.core ++ [core]` where `core` is the _module
tree_ from `paths.store.mod.core` (line 126) and `classified.core` is the
input-provided core module list (`Libraries/nix/sources/modules.nix:70-110`).
Two different things named `core`.

The formatting config, which is where the flake's own paths get re-derived:

```nix
# Modules/nix/global/shared/fmt/default.nix:154-167
  #~@ Nix-side eval: store-path commands, used by `nix fmt`.
  init = let
    flake.path = paths.store.src;
    module = {
      _module.args = {inherit flake lix;} // utils;
      imports = (importAllPaths ./.).value;
      projectRootFile = "flake.nix";
      programs = {
      };
      settings.global = {inherit (specs) excludes;};
    };
    config = mkConfig module;
  in
    config // config.build // {inherit module;};
```

### 5.5 Host/user fields the modules require with no default

Scan: `grep -rnE '\bhost\.[A-Za-z_.]+' Modules/nix/core Modules/nix/home`, keeping
only reads that are not inside a `defaultText`/`message`/`description`/`context`/`example`
literal and whose expression has no `or` fallback on the same statement.

Reads with no fallback, grouped by field:

| Field                                                   | Read at                                                                                                                                       |
| ------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------- |
| `host.name`                                             | `Modules/nix/core/environment/required.nix:30`                                                                                                |
| `host.hardware`                                         | `Modules/nix/core/users/default.nix:27`, `Modules/nix/core/programs/obs.nix:20`, `Modules/nix/core/hardware/filesystems.nix:20` (plus 2 more) |
| `host.hardware.hasAudio`                                | `Modules/nix/core/hardware/audio.nix:20`                                                                                                      |
| `host.hardware.hasBluetooth`                            | `Modules/nix/core/hardware/bluetooth.nix:35`, `Modules/nix/core/system/nix.nix:105`                                                           |
| `host.interface`                                        | `Modules/nix/core/interface/options.nix:10`, `Modules/nix/core/interface/review/options.nix:11`                                               |
| `host.interface.shell.interactive`                      | `Modules/nix/home/shells/core/nushell/default.nix:47`                                                                                         |
| `host.access.remote`                                    | `Modules/nix/home/editor/vscode/settings/app/remote.nix:11`                                                                                   |
| `host.capabilities.development`                         | `Modules/nix/core/programs/nix-ld.nix:23`                                                                                                     |
| `host.class`                                            | `Modules/nix/home/shells/tools/topgrade.nix:30`                                                                                               |
| `host.packages`                                         | `Modules/nix/home/browser/zen/search.nix:8`, `Modules/nix/home/browser/firefox/search.nix:8`                                                  |
| `host.paths`                                            | `Modules/nix/core/environment/variables.nix:8`                                                                                                |
| `host.system`                                           | `Modules/nix/core/system/nix.nix:124`                                                                                                         |
| `host.stateVersion`                                     | `Modules/nix/core/system/nix.nix:114`                                                                                                         |
| `host.locale`                                           | `Modules/nix/core/system/locale.nix:19`                                                                                                       |
| `host.shells.ai`                                        | `Modules/nix/home/ai/review/default.nix:13` (throws with a message), `Modules/nix/home/ai/review/runtime.nix:16`                              |
| `host.users.data.primary.interface.style.theme.variant` | `Modules/nix/core/interface/components/review/themes.nix:73` (has an `or` on a later segment)                                                 |

Reads that throw a message when missing rather than silently failing:
`Modules/nix/core/hardware/filesystems.nix:31,45` on
`host.devices.storage.mounts` / `host.storage.filesystemsRequired`.

### 5.6 What `mkCore` fills by default

```nix
# Libraries/nix/schema/core.nix:184-218 (excerpt)
  mkCore = {
    name,
    host,
    users,
    settings ? {},
    shells ? {},
    roots ? {},
    stems ? {},
    exclusions ? {},
    ...
  }: let
    userProfiles = users;
    normalized = normalize {
      record = host;
      protocol = defined.interface.displayProtocol;
    };
    resolvedPackages = recursiveUpdate (settings.pkg or settings.packages or {}) normalized.packages;

    derived = {
      inherit host name;
      stems = recursiveUpdate stems (host.paths.stems or {});
      roots = recursiveUpdate roots (host.paths.roots or {});
      paths = mkTree {inherit (derived) roots stems;};
      shells = recursiveUpdate shells (host.shells or {});

      exclusions = recursiveUpdate exclusions (host.exclusions or {});

      users = mkHome {
        inherit host;
        users = userProfiles;
        inherit (derived) roots stems;
      };

      user = derived.users.primary;
    };
```

```nix
# Libraries/nix/schema/core.nix:224-288 (excerpt)
    defined = {
      inherit
        (derived)
        name
        paths
        shells
        users
        exclusions
        ;

      settings =
        settings
        // {pkg = resolvedPackages;}
        // optionalAttrs (settings ? packages) {packages = resolvedPackages;};
      packages = resolvedPackages;
      libraries = settings.lib or settings.libraries or (host.libraries or {});

      id =
        if (host.id or null) != null
        then host.id
        else generateHexId {inherit name;};

      defaults.interface = host.defaults.interface or (host.interface or {});
      theme = _.schema.theme.mkTheme {inherit host;};

      interface = mkUI {
        inherit host;
        inherit (derived) user;
      };
      locale = mkLocale {
        inherit host;
        inherit (derived) user;
      };

      home = let
        src = repoRoot (host.paths.roots or {});
      in
        if src != null
        then src
        else throw "Host: '${name}' must explicitly set `paths.roots.repo` (or its alias `paths.roots.src`) to the path of the repo.";

      system = let
        sys = host.system or (host.specs.platform or null);
      in
        if sys != null
        then sys
        else throw "Host '${name}' must explicitly set 'system' or 'specs.platform'.";

      hardware = mkHardware {inherit host;};
      ai = mkAi host;
      access = mkAccess host;
      network = mkNetwork host;

      capabilities.development = mkDevelopmentCapability {
        inherit host;
        interactiveUsers = derived.users.interactive;
      };

      storage = mkStorage host;
    };
  in
    recursiveUpdate normalized defined;
```

So the **required-from-consumer set is the difference** between section 5.5 and
what `mkCore` supplies:

`mkCore` supplies, with defaults or derivation: `paths`, `shells`, `exclusions`,
`users`, `user`, `settings`, `packages`, `libraries`, `id`, `defaults.interface`,
`theme`, `interface`, `locale`, `hardware` (`Libraries/nix/schema/hardware.nix:32-57`
gives `hasEfi`/`hasAudio`/`hasBluetooth`/`hasPrinter`/`hasScanner`/`hasWebcam`/
`hasVideocam`/`hasDualBoot`/`hasNetwork`/`hasFilesystems`/`hasGui` all default
`false`, and `cpu`/`gpu`/`boot` structs), `ai`, `access`, `network`,
`capabilities.development`, `storage`.

Truly required from the consumer, with no default and no derivation:

| Field                                     | Failure mode                                                                                                                                                                                                                                |
| ----------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `system` (or `specs.platform`)            | throw at `Libraries/nix/schema/core.nix:270-275`                                                                                                                                                                                            |
| `paths.roots.repo` (or `paths.roots.src`) | throw at `Libraries/nix/schema/core.nix:263-268`                                                                                                                                                                                            |
| `host.hardware.hasAudio`                  | read unconditionally at `Modules/nix/core/hardware/audio.nix:20`; defaulted to `false` by `mkHardware` so it exists, but switches audio off                                                                                                 |
| `host.hardware.hasBluetooth`              | same, `Modules/nix/core/hardware/bluetooth.nix:35`                                                                                                                                                                                          |
| `host.interface.shell.interactive`        | `mkUI` supplies `interface`; the `shell.interactive` leaf must be a list to compare against in `Modules/nix/home/shells/core/nushell/default.nix:47`                                                                                        |
| `host.shells.ai`                          | `Modules/nix/home/ai/review/default.nix:13` throws with a message                                                                                                                                                                           |
| `host.users.*` structure                  | `hostUsers`/`homeUsers` read `host.users.enabled`/`host.users.interactive`/`host.users.names.elevated` with `or {}`/`or []`, so an empty set is valid                                                                                       |
| `class`                                   | `hostsByClass` defaults it to `"nixos"` (`Libraries/nix/modules/construction.nix:247`), but `API/nix/hosts/default.nix:13,14,136-142` documents it as required, and `Modules/nix/home/shells/tools/topgrade.nix:30` branches on it directly |

---

## 6. Layout

### 6.1 Tree

```sh
$ find API -type d | sort
API
API/nix
API/nix/ai
API/nix/ai/bots
API/nix/ai/bots/anthropologist
API/nix/ai/bots/architect
API/nix/ai/bots/assistant
API/nix/ai/bots/auditor
API/nix/ai/bots/coordinator
API/nix/ai/bots/developer
API/nix/ai/bots/intern
API/nix/ai/bots/librarian
API/nix/ai/bots/receptionist
API/nix/ai/bots/scribe
API/nix/ai/plugins
API/nix/ai/routing
API/nix/ai/rules
API/nix/ai/skills
API/nix/ai/skills/hermes-agent-docs
API/nix/ai/skills/hermes-agent-docs/references
API/nix/global
API/nix/hosts
API/nix/hosts/QBX
API/nix/hosts/review
API/nix/hosts/review/Preci
API/nix/hosts/review/Preci/api
API/nix/hosts/review/Preci/api/users
API/nix/hosts/review/Preci/api/users/craole
API/nix/hosts/review/Preci/api/users/craole/secrets
API/nix/hosts/review/Preci/libraries
API/nix/hosts/review/Preci/libraries/functions
API/nix/hosts/review/Preci/libraries/sources
API/nix/hosts/review/Preci/libraries/types
API/nix/hosts/review/Preci/libraries/types/host
API/nix/hosts/review/Preci/middleware
API/nix/hosts/review/Preci/modules
API/nix/hosts/review/Preci/modules/review
API/nix/hosts/review/Preci/tests
API/nix/options
API/nix/options/devices
API/nix/paths
API/nix/shells
API/nix/users
API/nix/users/cc
API/nix/users/craole
API/nix/users/craole/ai
API/nix/users/craole/config
API/nix/users/craole/config/programs
API/nix/users/craole/config/services
API/nix/users/craole/interface
API/nix/users/craole/packages
API/nix/users/craole/skills
API/nix/users/qyatt
API/rust
```

```sh
$ find API -name '*.nix' | wc -l
250
```

Domains, one line each: `hosts/` (identity records, one directory per machine),
`users/` (same shape, one per human), `global/` (repo metadata, library and
package policy), `shells/` (per-shell config, including `shells/ai`), `ai/`
(bots, routing, rules, skills, plugins, imported specially by `mkSchema`),
`paths/` (roots and stems), `options/devices/` (display and gpu option data),
`lib.nix` (a standalone nixpkgs-free lib, imported only by the review host's
`libraries/types/default.nix`).

### 6.2 One complete host `default.nix`

`API/nix/hosts/TheOracle/default.nix` (73 lines, the home-manager class host):

```nix
# API/nix/hosts/TheOracle/default.nix:1-12
let
  arch = "aarch64";
  os = "linux";
in {
  stateVersion = "25.05";
  system = "${arch}-${os}";
  class = "home-manager";
  id = "9ab9ae6f";

  paths = {
    roots.repo = "/home/craole-cc/Projects/craole-cc/dotDots";
  }
```

Remaining lines are the hardware and policy body; the full file is 73 lines.

### 6.3 One complete user `default.nix`

```nix
# API/nix/users/cc/default.nix:1-12 (the shortest complete user record)
{
  enable = true;
  description = "Craole-CC";
  # role = "guest";
  capabilities = {multimedia = {};};
  autoLogin = false;
  password = "$6$2o3rjHVZgXEuyZ97$PtmQa1PIOmKb6dAwZ0mZJUulAkJoCfj.qjJHgtusfVnIIsHmENcA7q8PV9I2PveOwdEdFWwMBgLu3a5HZavXC1";
  git = {
    name = "craole-cc";
    email = "134658831+craole-cc@users.noreply.github.com";
  };
}
```

`API/nix/users/craole/default.nix` is the larger reference: it imports
`./config`, `./ai`, `./interface`, `./packages`, `./skills` and merges them with
`//`.

### 6.4 The `templates` output today

```nix
# Libraries/nix/modules/construction.nix:486-488
    {
      templates = import paths.repo.kit.default.store;
    }
```

```nix
# Templates/nix/default.nix:1-51 (excerpt)
  mkTemplate = arg: let
    spec =
      if isAttrs arg
      then arg
      else {path = arg;};

    inherit (spec) path;

    defaultNix =
      if pathExists (path + "/default.nix")
      then import (path + "/default.nix") {}
      else {};

    description = spec.description or (defaultNix.description or "");
  in {
    inherit path description;
  };

  templates =
    {
      common = mkTemplate {
        path = ./common;
        description = "Common development utilities";
      };
      dev = mkTemplate {
        path = ./dev;
        description = "Common development utilities";
      };
      media = mkTemplate {
        path = ./media;
        description = "Comprehensive Media Environment";
      };

      rust = mkTemplate ./rust/comprehensive;
      # rust = mkTemplate {
      #   path = ./rust/comprehensive;
      #   description = "Rust development environment with AI Tools";
      # };
      rustspace = mkTemplate {
        path = ./rust/workspace;
        description = "Rust workspace with multiple crates";
      };
    }
    // {
      default = templates.rust;
    };
in
  templates
```

`Templates/nix/ai` and `Templates/nix/documentation` exist on disk but are not
exposed, because `Templates/nix/default.nix` builds an explicit attrset rather
than walking the directory.

`nix flake show` confirms six templates are exposed:

```text
├───templates
│   ├───common: template: Common development utilities
│   ├───default: template: Rust development environment with AI Tools
│   ├───dev: template: Common development utilities
│   ├───media: template: Comprehensive Media Environment
│   ├───rust: template: Rust development environment with AI Tools
│   └───rustspace: template: Rust workspace with multiple crates
```

---

## 7. Summary

**Where a consumer's `api` would have to be injected.** At exactly one seam:
`paths.repo.api.default.store`, supplied on the root call
(`import ./. { paths.repo.api.default.store = ./my-api; }`). Every consumer of
hosts and users funnels through it, directly (`Libraries/nix/default.nix:70`,
`Libraries/nix/tools/data/default.nix:19`) or through the `_defaults` default
(`Libraries/nix/schema/construction.nix:94`, used by `mkConfigurations` at
`Libraries/nix/modules/construction.nix:302` and by eight module call sites).
There is no second seam.

### Blocking points, each with a file:line

1. `default.nix:5` — `stores.api = ./API/nix;` is accepted and never read; the
   obvious-looking argument does nothing.
2. `Libraries/nix/default.nix:45` — `api.default.store = ../../API/nix;` is a
   hard-coded default, overridable only through `paths`.
3. `Libraries/nix/schema/construction.nix:94` — `api ? _defaults.paths.repo.api.default.store`
   inherits that same literal, so `mkSchema {}` cannot be aimed elsewhere.
4. `Libraries/nix/schema/construction.nix:103` — `import (api + "/ai")` is
   inside the `isPathLike` branch, so an attrset api cannot carry `ai` as data;
   it must be reachable as `api + "/ai/default.nix"`.
5. `Libraries/nix/modules/construction.nix:302` — `inherit (mkSchema {}) hosts;`
   bypasses the root `lib.schema`, so `mkConfigurations` and `checks`
   (`Modules/nix/global/shared/checks/default.nix:14`) read hosts through two
   different paths that agree only by coincidence.
6. `Libraries/nix/modules/construction.nix:412` — `hosts ? schema.hosts or {}`
   with `schema ? _default.schema or {}`; `_default.schema` is always `null`
   because `schema` is merged after the library modules are scanned, so this
   default is dead code that reads as if it were a seam.
7. `Libraries/nix/default.nix:43-44` — `src.store = ../../.;` and
   `lib.default.store = ./.;` pin the repo root and the library; the latter is
   scanned at `Libraries/nix/_/default.nix:52`, so the library is always this
   repo's.
8. `Libraries/nix/sources/modules.nix:70-110,128-140` — input modules are
   hard-coded by flake-input name, and every one is `or {}`, so a consumer with
   differently named inputs loses them silently.
9. `default.nix:9-52` — the root's own `defaults` block wins over a caller's
   `defaults` on `inputs`, `configurations.enable`, and `utilities.enable`.

**Is `import ./. { api = ...; }` viable?** Not as written. The root has no
`api` formal argument, `stores.api` is dead, and passing a top-level `api` lands
in `args` and is never read. The viable form is
`import ./. { paths.repo.api.default.store = ./my-api; }`, which is already
exercised in-repo by `Tests/nix/schema/packages.nix:73`, where `api` is not a
path at all but an attrset with `paths`, `users`, and `hosts`, and
`Libraries/nix/filesystem/resolution.nix:150-168` documents all three accepted
shapes (`path`, `importAttrs` result, unwrapped attrset). The gaps that remain
before a consumer flake can stand alone: `api/ai` must still be a directory
(point 4), and hosts must still be data attrsets keyed by directory name for the
path branch, or equivalent attrsets for the attrset branch. Items 7 through 9
mean the consumer's api controls _data_ while this repo keeps supplying the
library, the modules, and the input wiring.

{
  __,
  __defaults,
  ...
}: let
  __exports = {
    internal = {
      inherit mkSchema;
      inherit (__.schema.applications) mkApplications;
      inherit (__.schema.hardware) mkHardware;
      inherit (__.schema.home) mkHome;
      inherit (__.schema.io) mkKeyboard mkHyprKeybinds;
      inherit (__.schema.locale) mkLocale;
      inherit (__.schema.settings) mkSettings;
      inherit (__.schema.ui) mkUI;
    };
    external = {inherit mkSchema;};
  };

  inherit (__.attrsets.access) attrNames;
  inherit (__.attrsets.construction) listToAttrs optionalAttrs;
  inherit (__.attrsets.transformation) mapAttrs;
  inherit (__.filesystem.predicates) isPathLike pathExists;
  inherit (__.filesystem.resolution) pathAttrs;
  inherit (__.filesystem.traversal) foldersToExclude readDir importAttrs;
  inherit (__.schema.core) mkCore;
  inherit (__.schema.home) mkUsers;
  inherit (__.schema.packages) merge;
  inherit (__.schema.settings) mkSettings;
  inherit (__.types.predicates) isAttrs;

  /**
  Import one identity domain (`hosts`, `users`) child directory at a time.

  This mirrors `filesystem.importAttrs` - each immediate subdirectory is
  imported and keyed by its on-disk name, with the domain `default.nix`
  recursively merged underneath - but decides per child whether it qualifies,
  instead of importing the whole domain and discovering the problem afterwards.

  A host still on the self-contained host-system contract has a `default.nix`
  that is a function rather than a data attrset. `importAttrs` cannot skip it:
  `recursiveUpdate` against a lambda throws while the domain attrset is being
  built, so the whole schema fails before any caller can filter the result.
  Qualifying each child first keeps such a host out of the schema entirely -
  it is simply not a schema host yet - while every host that does declare a
  data attrset keeps the normal merge semantics.

  # Type
  ```nix
  importIdentities :: path -> AttrSet
  ```
  */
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

  /**
  Enrich each declared host and user from the API.

  Host and user identity records are atomic at their named `default.nix`.
  Nested directories below a host/user belong to that identity but must not
  replace its profile data. Other API domains may remain recursively shaped.
  No active host is inferred here.
  */
  mkSchema = {
    api ? __defaults.paths.repo.api.default.store,
    base ? ../../../API/nix,
    ...
  }: let
    identities = name: fallback:
      if isPathLike api
      then importIdentities (api + "/${name}")
      else mapAttrs (_name: record: merge {} record) fallback;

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

    raw =
      api'
      // {
        global = api'.global or {};
        paths = api'.paths or (api'.global.paths or (import (base + "/paths")));
        shells = api'.shells or {};
        users = identities "users" (api'.users or {});
        hosts = identities "hosts" (api'.hosts or {});
      };

    inherit (raw) paths;
    users = mkUsers {inherit (raw) users;};
    hosts =
      mapAttrs (
        name: host:
          mkCore (
            {
              settings = mkSettings {
                inherit (raw) global;
                inherit host;
              };
              inherit host name;
              inherit (raw) shells users;
            }
            // paths
          )
      )
      raw.hosts;
  in
    raw
    // {
      inherit hosts users;
    };
in
  __exports.internal // {__rootAliases = __exports.external;}

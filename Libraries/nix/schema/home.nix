{__, ...}: let
  inherit (__.attrsets.access) attrNames attrValues;
  inherit (__.attrsets.construction) listToAttrs optionalAttrs;
  inherit (__.attrsets.aggregation) recursiveUpdate;
  inherit (__.attrsets.transformation) mapAttrs filterAttrs;
  inherit (__.lists.access) head length;
  inherit (__.lists.predicates) elem;
  inherit (__.lists.transformation) sort;
  inherit (__.strings.construction) hashToInt;
  inherit (__.filesystem.construction) mkTree;
  inherit (__.schema.packages) merge normalize policyFields;
  inherit (__.schema.ui) mkUI;
  inherit (__.schema.fonts) getFonts;
  inherit (__.schema.theme) mkTheme;
  inherit (__.types.predicates) isList;

  mkUser = {
    name,
    user,
    host ? {},
    stems ? {},
    roots ? {},
  }: let
    normalized = normalize {
      record = user;
      protocol = (mkUI {inherit host user;}).displayProtocol;
    };
    firewallTCPPorts =
      user.firewall.tcp.ports or (
        host.firewall.tcp.ports or (host.defaults.firewall.tcp.ports or [])
      );
    uid =
      if (user.uid or null) != null
      then user.uid
      else
        hashToInt {
          seed = "users/${name}";
          min = 1000;
          max = 60000;
        };
  in
    normalized
    // {firewall.tcp.ports = firewallTCPPorts;}
    // optionalAttrs (user ? interface) {
      interface = (removeAttrs user.interface ["theme"]) // {fonts = getFonts user;};
    }
    // {
      inherit uid;
      git = let
        record = user.git or {};
      in
        if isList record
        then {
          identities = map (identity: let
            licence = identity.license or (identity.licence or {});
          in
            (removeAttrs identity ["licence"])
            // {
              license =
                optionalAttrs (licence ? author || licence ? name) {
                  author = licence.author or licence.name;
                }
                // optionalAttrs (licence ? default || licence ? type) {
                  default = licence.default or licence.type;
                };
            })
          record;
        }
        else record;
      theme = recursiveUpdate (user.theme or {}) (
        user.interface.theme or {}
      );
      paths = mkTree {
        stems = recursiveUpdate stems (user.paths.stems or {});
        roots =
          recursiveUpdate roots (user.paths.roots or {})
          // {
            home = user.paths.roots.home or "/home/${name}";
            xdg = user.paths.roots.xdg or user.paths.roots.home or "/home/${name}";
          };
        vars = {UID = toString uid;};
      };
    };

  mkUsers = {
    users,
    stems ? {},
    roots ? {},
  }:
    mapAttrs (name: user: mkUser {inherit name user roots stems;}) users;

  /**
  Role priority rankings used for primary user selection.
  Lower value = higher priority. Roles not listed default to 999.
  */
  rolePriority = {
    "administrator" = 1;
    "admin" = 2;
    "developer" = 3;
    "poweruser" = 4;
    "service" = 5;
    "guest" = 6;
  };

  /**
  Convert a host's principals list into an attrset keyed by principal name.

  Type: getPrincipals :: Host -> AttrSet

  Arguments:
    host: A host config containing a `principals` list, each with at least a `name` field.

  Returns an attrset of `{ name = principal; }` pairs.
  */
  getPrincipals = host:
    listToAttrs (
      map (p: {
        inherit (p) name;
        value = p;
      })
      host.principals
    );

  /**
  Merge defaults, host principal preferences, then global user preferences.
  `enable`, `autoLogin`, and `role` are always sourced from the principal -
  never from global user data - so host intent cannot be overridden.

  Type: getAll :: { users :: AttrSet, host :: Host } -> AttrSet

  Arguments:
    users: Global user definitions (e.g. from a users module).
    host:  Host config containing a `principals` list.

  Returns an attrset of merged user configs keyed by username.
  */
  getAll = {
    users,
    host,
  }:
    mapAttrs (
      name: hostUser: let
        userData = users.${name} or {};
        userDataFiltered = removeAttrs userData [
          "enable"
          "autoLogin"
          "role"
          "profile"
          "profiles"
        ];
        profileName = hostUser.profile or null;
        profile = userData.profiles.${profileName} or (throw "Unknown profile for user ${name}: ${profileName}");
        merged = merge (merge {
            packages = removeAttrs (host.packages or {}) policyFields;
            applications = host.applications or {};
          }
          hostUser)
        userDataFiltered;
      in
        if profileName == null
        then merged
        else (removeAttrs merged ["applications"]) // {
          packages = profile.packages;
          applications = profile.applications or {};
          interface = recursiveUpdate (merged.interface or {}) (profile.interface or {});
        }
    ) (getPrincipals host);

  /**
  Like `getAll`, but guarantees at least one user has `enable = true`.
  If no principal is enabled, the first principal is force-enabled and
  assigned the `administrator` role if it has none.

  Type: getAllWithDefault :: { users :: AttrSet, host :: Host } -> AttrSet

  Arguments:
    users: Global user definitions.
    host:  Host config containing a `principals` list.

  Throws if no principals are defined at all.
  */
  getAllWithDefault = {
    users,
    host,
  }: let
    all = getAll {inherit users host;};
    principal =
      if all == {}
      then throw "No users defined"
      else head (attrNames all);
  in
    if filterAttrs (_: u: u.enable) all == {}
    then
      all
      // {
        ${principal} =
          all.${principal}
          // {
            enable = true;
            role = all.${principal}.role or "administrator";
          };
      }
    else all;

  /**
  Filter a user attrset to only users with `enable = true`.

  Type: getEnabled :: AttrSet -> AttrSet

  Arguments:
    users: Any attrset of user configs.
  */
  getEnabled = users: filterAttrs (_: u: u.enable) users;

  /**
  Filter a user attrset to enabled, interactive (human) users only.
  Excludes `service` and `guest` roles, who must never own a login
  session or be selected as the primary user.

  Type: getInteractive :: AttrSet -> AttrSet

  Arguments:
    users: Any attrset of user configs.
  */
  getInteractive = users:
    filterAttrs (_: u: (u.role or "") != "service" && (u.role or "") != "guest") (getEnabled users);

  /**
  Filter a user attrset to only users with `autoLogin = true`.

  Type: getAutoLogin :: AttrSet -> AttrSet

  Arguments:
    enabledUsers: An attrset of already-enabled user configs.
  */
  getAutoLogin = enabledUsers: filterAttrs (_: u: u.autoLogin) enabledUsers;

  /**
  Filter a user attrset to users with a known role, and annotate each
  with `_rank` (from `rolePriority`) for use in primary user selection.
  Lower rank = higher privilege. Only enabled users are considered.
  Users with unknown roles are excluded.

  Type: getElevated :: AttrSet -> AttrSet

  Arguments:
    users: Any attrset of user configs.
  */
  getElevated = users:
    mapAttrs (_: u: u // {_rank = rolePriority.${u.role or "guest"} or 999;}) (
      filterAttrs (_: u: elem (u.role or "") (attrNames rolePriority)) (getEnabled users)
    );

  /**
  Select the primary user by the following precedence:
    1. First auto-login user.
    2. Highest-privilege elevated user (lowest `_rank` value).
    3. First interactive user.
    4. `{}` if no users are available.

  Type: getPrimary :: { autoLogin :: AttrSet, elevated :: AttrSet, interactive :: AttrSet } -> AttrSet

  Arguments:
    autoLogin:   Users with `autoLogin = true`.
    elevated:    Users with a known role, annotated with `_rank`.
    interactive: All enabled, non-service, non-guest users.
  */
  getPrimary = {
    autoLogin ? {},
    elevated ? {},
    interactive ? {},
  }:
    if autoLogin != {}
    then head (attrValues autoLogin)
    else if elevated != {}
    then head (sort (a: b: a._rank < b._rank) (attrValues elevated))
    else if interactive != {}
    then head (attrValues interactive)
    else {};

  /**
  Produce a fully enriched user summary for a host.

  Type: enriched :: { host :: Host, users :: AttrSet } -> { names :: AttrSet, count :: AttrSet, data :: AttrSet }

  Arguments:
    host:  Host config containing a `principals` list.
    users: Global user definitions.

  Returns:
    names: Attrset of username lists - `all`, `enabled`, `interactive`, `elevated`, `autoLogin`, `primaryUser`.
    count: Attrset of counts   - `total`, `enabled`, `interactive`, `elevated`.
    data:  Attrset of full user configs - `all`, `enabled`, `interactive`, `elevated`, `autoLogin`, `primary`.

  The flat data aliases are retained temporarily for callers that have not yet
  migrated to `users.data.*`.
  */
  mkHome = {
    host,
    users,
    stems ? {},
    roots ? {},
  }: let
    enrich = mapAttrs (name: user: let
      profile = mkUser {inherit name user host stems roots;};
    in
      profile
      // {
        theme = mkTheme {
          inherit host;
          user = profile;
        };
      });

    all = enrich (getAll {inherit host users;});
    enabled = getEnabled (enrich (getAllWithDefault {
      inherit host users;
    }));
    interactive = getInteractive enabled;
    autoLogin = getAutoLogin interactive;
    elevated = getElevated interactive;
    primary = getPrimary {inherit autoLogin elevated interactive;};

    names = {
      all = attrNames all;
      primaryUser =
        if primary != {}
        then head (attrNames primary)
        else null;
      enabled = attrNames enabled;
      interactive = attrNames interactive;
      elevated = attrNames elevated;
      autoLogin = attrNames autoLogin;
    };

    count = {
      total = length names.all;
      enabled = length names.enabled;
      interactive = length names.interactive;
      elevated = length names.elevated;
    };

    data = {
      inherit all autoLogin elevated enabled interactive primary;
    };
  in
    {
      inherit count data names;
    }
    // data;
in {inherit mkHome mkUser mkUsers getPrincipals getAll;}

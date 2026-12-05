{__, ...}: let
  inherit (__.attrsets.resolution) package;
  inherit (__.lists.predicates) isIn;
  inherit (__.attrsets.construction) mapAttrs;
  inherit (__.lists.access) head;
  inherit (__.lists.construction) optionals;

  exports = {
    internal = {
      inherit
        mkSudoRules
        hostUsers
        homeUsers
        adminNames
        adminUsers
        mkUsers
        ;
    };
    external = {
      mkCoreUsers = mkUsers;
    };
  };

  /**
  Creates passwordless sudo rules for admin users.

  Type: [String] -> [AttrSet]

  Example:
    mkSudoRules ["alice" "bob"]
    => [
      { users = ["alice"]; commands = [{ command = "ALL"; options = ["SETENV" "NOPASSWD"]; }]; }
      { users = ["bob"]; commands = [{ command = "ALL"; options = ["SETENV" "NOPASSWD"]; }]; }
    ]
  */
  mkSudoRules = admins:
    map (name: {
      users = [name];
      commands = [
        {
          command = "ALL";
          options = ["SETENV" "NOPASSWD"];
        }
      ];
    })
    admins;

  /**
  Get all enabled users from host configuration.

  Type: AttrSet -> AttrSet

  Returns: An attribute set of enabled users with their configurations
  */
  hostUsers = host: host.users.enabled or {};

  /**
  Get users eligible for home-manager configuration.
  Delegates to the `interactive` user set, which already excludes
  service accounts and guests.

  Type: AttrSet -> AttrSet

  Returns: An attrset of enabled, interactive users.
  */
  homeUsers = host: host.users.interactive or {};

  /**
  Get list of admin user names.

  Type: AttrSet -> [String]

  Returns: List of usernames with elevated privileges
  */
  adminNames = host: host.users.names.elevated or [];
  adminUsers = host: host.users.elevated or {};

  /**
  Main user configuration builder.
  Creates NixOS users, home-manager configurations, and sudo rules.

  Type: { host, pkgs, homeModules, specialArgs, src, ... } -> AttrSet

  Arguments:
    - host: Host configuration containing user definitions
    - pkgs: Nixpkgs package set
    - homeModules: Available home-manager modules
    - specialArgs: Extra arguments to pass to home-manager
    - src: Source path for additional configurations

  Returns: Configuration attribute set containing:
    - security.sudo: Sudo configuration for admin users
    - users: System user and group definitions
    - home-manager: Per-user home-manager configurations

  Example:
    mkUsers {
      host = { users.enabled = { alice = { role = "admin"; }; }; };
      pkgs = pkgs;
      homeModules = {};
      specialArgs = {};
      src = ./.;
    }
  */
  mkUsers = {
    host,
    pkgs,
    ...
  }: {
    security.sudo = {
      execWheelOnly = true;
      extraRules = mkSudoRules (adminNames host);
    };

    users = {
      #> Create a private group for each user
      groups = mapAttrs (_: _: {}) (hostUsers host);

      #> Configure all system users (including service accounts)
      users = mapAttrs (name: user: {
        isNormalUser = user.role != "service";
        isSystemUser = user.role == "service";
        description = user.description or name;
        hashedPassword = user.password or null;
        group = name;
        extraGroups =
          (
            optionals
            (user.role or null != "service")
            ["users"]
          )
          ++ (
            optionals
            (isIn (user.role or null) ["admin" "administrator"])
            ["wheel"]
          )
          ++ (
            optionals
            (host.devices.network != [])
            ["networkmanager"]
          );
        shell = package {
          inherit pkgs;
          target = head (user.shells or ["bash"]);
        };
        openssh.authorizedKeys.keys = user.sshKeys or [];
      }) (hostUsers host);
    };
  };
in
  exports.internal // {__rootAliases = exports.external;}

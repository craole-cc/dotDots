{
  config,
  __,
  user,
  pkgs,
  ...
}: let
  inherit (__.modules.construction) mkConfig mkContext;
  inherit (__.options.construction) mkEnable;
  inherit (__.applications.registry) resolve;
  inherit (__.applications.runtime) resolvePackage;
  inherit (__.attrsets.construction) listToAttrs;
  inherit (__.lists.predicates) elem;
  inherit (__.lists.selection) filter;
  inherit (__.strings.construction) toJSON;

  context = mkContext {
    inherit config;
    dom = "browser";
    mod = "chromium";
  };

  selections = user.packages.browser or ((__.schema.packages.resolve {record = user;}).browser or []);
  supported = ["chromium" "brave" "google-chrome" "google-chrome-beta" "google-chrome-dev" "vivaldi" "microsoft-edge"];
  browsers = filter (app: elem app.names.package supported) (
    map (value: resolve {inherit value;}) selections
  );
  enable = browsers != [];

  common = import ./cli.nix;
  programs = listToAttrs (map (app: {
      name = app.names.package;
      value =
        common
        // (if elem app.names.package ["google-chrome" "google-chrome-beta" "google-chrome-dev"] then {} else import ./extensions.nix)
        // {
          enable = true;
          package = resolvePackage {inherit app pkgs;};
        };
    })
    browsers);
in
  mkConfig {
    inherit context;
    options = {
      enable = mkEnable {
        inherit context;
        condition = enable;
      };
    };
    outputs = {
      inherit programs;
      home.sessionVariables._dbg_CHROMIUM = toJSON (map (app: app.name) browsers);
    };
  }

{
  config,
  host,
  __,
  style,
  user,
  paths,
  ...
}: let
  inherit (__.modules.construction) mkConfig mkContext mkMerge;
  inherit (__.options.construction) mkEnable;
  inherit (__.applications.registry) resolve;
  inherit (__.strings.transformation) normalize;
  inherit (__.schema.packages) selectedPackages;

  context = mkContext {
    inherit config;
    dom = "browser";
    mod = "zen";
  };

  allowed = map normalize (selectedPackages user);
  selections = user.packages.browser or ((__.schema.packages.resolve {record = user;}).browser or []);

  browser = value:
    resolve {
      inherit value;
      category = "browser";
    };

  maybeBrowser = value:
    if value == null || value == ""
    then null
    else let
      result = builtins.tryEval (browser value);
    in
      if result.success
      then result.value
      else null;

  isZen = app: app != null && (app.family or "") == "zen";

  browsers = map maybeBrowser selections;
  allowedZen = builtins.filter isZen (
    builtins.filter
    (app: app != null)
    (map maybeBrowser allowed)
  );

  requestedZen = builtins.filter isZen browsers ++ allowedZen;
  selectedZen =
    if requestedZen != []
    then builtins.head requestedZen
    else null;

  enable = selectedZen != null;
  dmsEnabled = config.programs.dank-material-shell.enable or false;
  dmsZenCss = "${config.xdg.configHome}/dms/zen.css";
in
  mkConfig {
    inherit context;
    options.enable = mkEnable {
      inherit context;
      condition = enable;
    };
    outputs = {
      programs.zen-browser = {
        enable = true;
        profiles.${user.name} = mkMerge [
          (
            if dmsEnabled
            then {
              # DMS's native Zen Matugen template writes this file. Keep the
              # profile declarative and import the mutable generated palette
              # rather than duplicating DMS colors in Nix.
              userChrome = ''
                @import url("file://${dmsZenCss}");
              '';
            }
            else {}
          )
          (import ./bookmarks.nix)
          (import ./containers.nix {inherit config user;})
          (import ./search.nix {inherit host;})
          (import ./settings.nix {inherit style;})
        ];
        policies = mkMerge [
          (import ./policies.nix {inherit paths;})
          (import ./extensions.nix {inherit __;})
          (import ./preferences.nix {inherit __;})
        ];
      };
    };
  }

{
  repo = {
    name = "dots";
    url = "https://github.com/craole-cc/dotDots.git";
    prefix = ".";
    top = "_";
  };

  libraries = {
    collisionStrategy = "warn";
    allowAliases = false;
    allowTests = false;
    name = "lix";
  };

  packages = {
    unstable = true;
    allowUnfree = true;
    allowBroken = false;
    allowUnsupportedSystem = true;
    # inputs.home.exclude = {
    #   packages = []; # never collected
    #   flatten = ["helix" "niri"]; # in fromInputs, but don't replace pkgs.<name>
    # };
  };

  environment = {
    LANG = "en_US.UTF-8";
    TIME = "UTC";

    SHELL = "/bin/bash";
    EDITOR = "hx";
    VISUAL = "code";
    PAGER = "less";
    BROWSER = "zen";
    TERMINAL = "ghostty";

    LOCALHOST = "127.0.0.1";
    NIXPKGS_ALLOW_UNFREE = "1";
  };
}

{pkgs, ...}: {
  home.packages = [pkgs.onefetch];

  # Onefetch reads this file in versions that support its JSONC configuration.
  xdg.configFile."onefetch/config.jsonc".text = ''
    {
      "number-of-authors": 5
    }
  '';
}

let
  projects = (import ../../paths).stems.home.projects;
in
  {
    profiles.server = import ./server.nix;
    imports = [./config];
    ai = {
      # hermes = import ./ai/hermes.nix;
    };
    description = "Craig 'Craole' Cole";
    password = "$6$2o3rjHVZgXEuyZ97$PtmQa1PIOmKb6dAwZ0mZJUulAkJoCfj.qjJHgtusfVnIIsHmENcA7q8PV9I2PveOwdEdFWwMBgLu3a5HZavXC1";
    paths = {
      stems.home.prj.cc = projects ++ ["craole-cc"];
      pics = "home:Pictures";
      dlds = "home:Downloads";
      avatars.session = "home:.face";
      wallpapers = "home:Pictures/Wallpapers";
    };
  }
  // (import ./interface)
  // (import ./packages)
  // (import ./skills)

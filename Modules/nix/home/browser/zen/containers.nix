{config, user}: let
  profile = config.programs.zen-browser.profiles.${user.name};

  pinsForce = true;
  pins = {
    "GitHub" = {
      workspace = profile.spaces."Rendezvous".id;
      url = "https://github.com";
      position = 101;
      isEssential = false;
    };
    "WhatsApp Web" = {
      workspace = profile.spaces."Rendezvous".id;
      url = "https://web.whatsapp.com/";
      position = 102;
      isEssential = false;
    };
    "Telegram Web" = {
      url = "https://web.telegram.org/k/";
      position = 103;
      isEssential = true;
    };
  };

  containersForce = true;
  containers = {
    Shopping = {
      color = "yellow";
      icon = "dollar";
      id = 2;
    };
  };

  spacesForce = true;
  spaces = {
    "Rendezvous" = {
      icon = "🎭";
      position = 1000;
      theme = {
        type = "gradient";
        colors = [
          {
            red = 216;
            green = 204;
            blue = 235;
            algorithm = "floating";
            type = "explicit-lightness";
          }
        ];
        opacity = 0.8;
        texture = 0.5;
      };
    };
    "Research" = {
      icon = "💌";
      position = 1001;
      theme = {
        type = "gradient";
        colors = [
          {
            red = 171;
            green = 219;
            blue = 227;
            algorithm = "floating";
            type = "explicit-lightness";
          }
        ];
        opacity = 0.2;
        texture = 0.5;
      };
    };
    "Shopping" = {
      icon = "💸";
      container = containers."Shopping".id;
      position = 1002;
    };
    "Big Big Big Problem" = {
      icon = "😫";
      position = 1003;
    };
  };
in {
  inherit
    containersForce
    containers
    pins
    pinsForce
    spaces
    spacesForce
    ;
}

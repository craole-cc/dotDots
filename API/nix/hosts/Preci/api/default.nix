{
  stateVersion = "26.05";
  system = "x86_64-linux";
  class = "nixos";
  name = "Preci";
  id = "91ba73c7";
  description = "Dell Precision M2800";
  type = "laptop";

  cpu = {
    arch = "x86_64";
    brand = "intel";
    family = 6;
    model = 60;
    flags = [
      # only the ones your ladder keys on, or the full set — either works
      "avx2"
      "bmi2"
      "fma"
      "movbe"
      "sse4_2"
      "cx16"
      "lahf_lm"
      "popcnt"
    ];
  };

  paths = {
    roots = let
      src = "/home/craole-cc/Projects/dotDots";
      run = src + "/API/nix/hosts/Preci";
    in {inherit src run;};
  };

  localisation = {
    latitude = 18.015;
    longitude = -77.49;
    city = "Mandeville, Jamaica";
    timeZone = "America/Jamaica";
    defaultLocale = "en_US.UTF-8";
  };

  functionalities = {
    audio = {}; #? yes
    battery = {}; #? yes
    bluetooth = {}; #? yes
    efi = {}; #? no
    gpu = {}; #? yes internal
    keyboard = {}; #? Internal broken, using external
    network = {}; #? yes
    nvme = {}; #? no
    secureboot = {}; #?no
    storage = {}; #? yes
    touchpad = {}; #? yes
    tpm = {};
    video = {}; #? yes
    virtualization = {};
    vpn = {}; #? yes
    webcam = {}; #? yes
    wired = {}; #? yes
    wireless = {}; #? yes
  };

  interface = {
    boot.loader = {
      manager = "grub";
      device = "/dev/sda";
      timeout = 1;
    };
    desktops = ["plasma"];
  };

  packages = {
    # kernel = "cachy";
    launchers = ["vicinae"];
    common = [
      "helix"
      "brave"
      "freetube"
      "ghostty"
      "qimgv"
      "mpv"
      "yazi"
      "starship"
    ];
  };

  principals = let
    name = "craole";
  in [
    ((import ./users/craole)
      // {
        inherit name;
        uid = 1000;
        role = "administrator";
        enable = true;
        autoLogin = true;
      })
  ];
}

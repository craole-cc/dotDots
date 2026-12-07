{
  config,
  host,
  __,
  ...
}: let
  context = mkContext {
    inherit config;
    dom = "hardware";
    mod = "audio";
  };
  inherit (__.modules.construction) mkConfig mkContext;
  inherit (__.options.construction) mkEnable;
in
  mkConfig {
    inherit context;
    options = {
      enable = mkEnable {
        inherit context;
        condition = host.hardware.hasAudio;
      };
    };
    outputs = {
      services.pipewire = {
        enable = true;
        # alsa.enable = true;
        # alsa.support32Bit = true;
        pulse.enable = true;
        wireplumber.enable = true;
      };
      services.pulseaudio.enable = false;
      security.rtkit.enable = true;
    };
  }

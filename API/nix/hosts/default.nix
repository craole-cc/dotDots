/**
{
  imports = []; #? Extra Nix files or modules to import
  # Hardware-derived models are appended after your choices, with duplicates removed.
  ai.ollama.disableDefaults = false; #? Set true to install only explicitly configured models
  # Each role accepts a string or a list in priority order. All models are
  # installed; the first is preferred. Automatic fallback depends on the consumer.
  ai.ollama.models = {
    autocomplete = "qwen2.5-coder:1.5b-base-q4_K_M"; #? Preferred completion model
    chat = ["qwen3:4b-instruct" "qwen3:0.6b"]; #? String or ordered list; first model is preferred, all are installed
  };
  stateVersion = null; #? REQUIRED: NixOS state version (e.g. "25.05")
  system = null; #? REQUIRED: Target system architecture (e.g. "x86_64-linux", "aarch64-linux")
  class = null; #? REQUIRED: System classification (e.g. "nixos", "home-manager")
  id = null; #? AUTO-GENERATED: Unique host hash ID if omitted
  paths = {
    src = "/etc/nixos"; #? System flake location path
    wallpapers = null; #? Path to wallpaper directory or image file
  };
  packages = {
    allowUnstable = true;
    allowUnfree = true;
    allowBroken = false;
    kernel = null;
    #? Other groups accept strings, lists or primary/secondary/tertiary
    #? attrsets, as documented in API/nix/users/default.nix. Explicit roles
    #? lead the final list; nixpkgs policy fields above retain their types.
  };
  caches = {
    nyx = {
      subs = ["https://geo-mirror.chaotic.cx/"];
      keys = ["nyx.chaotic.cx-1:CNZOSlPJO5F0utqsPzkZbHkkD7YzNDWHGG6PqS30wMc="];
    };
    numtide = {
      subs = ["https://cache.numtide.com"];
      keys = ["niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="];
    };
  };
  modules = []; #? List of custom NixOS/home-manager module names to enable
  specs = {
    machine = null; #? Machine form factor (e.g. "desktop", "laptop", "server", "vm")
    cpu = {
      arch = null; #? REQUIRED: CPU architecture type (e.g. "x86_64", "aarch64")
      brand = null; #? REQUIRED: CPU manufacturer (e.g. "amd", "intel", "ampere")
      powerMode = null; #? Power management profile (e.g. "performance", "powersave", "balanced")
      cores = null; #? REQUIRED: Total number of physical/logical CPU cores
    };
    gpu = {
      primary = null; #? Primary GPU identifier/driver (e.g. "nvidia", "amd", "intel")
      secondary = null; #? Secondary GPU identifier (for hybrid graphics setups)
      mode = null; #? GPU operational mode (e.g. "hybrid", "integrated", "discrete")
    };
  };
  devices = {
    storage = {
      boot = {}; #? Boot partition/loader device configuration
      mounts = {}; #? Filesystem mounts and block device layout
      swap = []; #? List of swap devices or swap files
    };
    network = []; #? Network interface hardware devices
    display = {}; #? Display monitors, outputs, and resolutions
  };
  locale = {
    latitude = 18.015; #? Geographic latitude for night light / geolocation
    longitude = -77.49; #? Geographic longitude for night light / geolocation
    city = "Mandeville, Jamaica"; #? City name identifier
    locator = null; #? Custom location locator code like "geoclue2"
    timeZone = "America/Jamaica"; #? System time zone
    defaultLocale = "en_US.UTF-8"; #? Primary locale configuration
  };
  functionalities = []; #? High-level functional features to enable (e.g. ["gaming", "virtualization"])
  access = {
    ssh = null; #? Host SSH public key string
    age = null; #? Host age key string for secret management (SOPS/agenix)
    remote = {
      ssh = {
        enable = true; #? Enable SSH server access
        keyOnly = true; #? Restrict SSH access to pubkey authentication only
      };
      tailscale = {
        enable = true; #? Enable Tailscale mesh VPN daemon
      };
      guacamole = {
        enable = false; #? Enable the Tailscale-only Guacamole web gateway
        userMappingXml = null; #? Credentialed VNC/RDP/SSH connection mapping
        desktopUser = null; #? Logged-in user whose Wayland desktop to share
        passwordHash = null; #? MD5 hash for the generated Guacamole login
      };
      caddy = {
        enable = false; #? Enable Caddy reverse proxy server
      };
    };
    firewall = {
      enable = true; #? Firewall enabled by default for safe baseline
      trustedInterfaces = [
        #? Trust Tailscale traffic automatically
        "tailscale0"
      ];
      tcp = {
        ranges = []; #? Keep empty; set per-host if needed
        ports = []; #? Keep empty; modules/hosts add what they use
      };
      udp = {
        ranges = []; #? Keep empty
        ports = []; #? Keep empty
      };
    };
    nameservers = [
      "1.1.1.1" #? Fallback DNS resolver if Tailscale is offline
      "1.0.0.1"
    ];
    vpn = {
      configFile = null; #? Path to host-specific VPN configuration file
      apps = []; #? Applications routed exclusively through VPN
    };
  };
  network = {
    backend = "networkmanager"; #? Network management backend (e.g. "networkmanager", "systemd-networkd")
  };
  principals = []; #? Primary system user profiles and administrative accounts
  interface = {
    headless = false; #? Skip graphical Home Manager defaults
    bootLoader = "systemd-boot"; #? Boot loader selector (e.g. "systemd-boot", "grub")
    bootLoaderTimeout = 1; #? Boot menu timeout delay in seconds
    displayManager = null; #? Display manager service (e.g. "sddm", "gdm", "lightdm")
    desktopEnvironment = null; #? Desktop environment (e.g. "plasma", "gnome", "xfce")
    windowManager = null; #? Standalone window manager (e.g. "hyprland", "sway", "i3")
    displayProtocol = "wayland"; #? Display server protocol ("wayland" or "x11")
    keyboard = {
      modifier = "SUPER"; #? Main window manager modifier key ("SUPER" or "ALT")
      swapCapsEscape = false; #? Remap Caps Lock key to Escape key
    };
  };
}
  required = [
    ["paths" "src"]
    ["stateVersion"]
    ["system"]
    ["class"]
    ["specs" "cpu" "arch"]
    ["specs" "cpu" "brand"]
    ["specs" "cpu" "cores"]
  ];
  target = ./.;
}
*/
{}

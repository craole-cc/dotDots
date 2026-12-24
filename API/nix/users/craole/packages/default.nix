let
  ai = [
    "open-bot"
    "chatgpt"
    "antigravity"
    "opencode"
    "claude-desktop"
    "pi"
    "deepseek"
    # "hermes-desktop"
    "claude-code"
    "codex"
    "ollama"
    "continue"
    "llmhop"
  ];

  panel = [
    "dms"
    # "caelestia"
  ];

  browser = [
    "chromium"
    "zen-twilight"
    "google-chrome"
    "thunderbird"
    "brave"
    "firefox"
  ];

  editor = [
    "helix"
    (builtins.head ide)
    # "neovim"
  ];

  ide = [
    "vscode-fhs"
    "antigravity-ide"
    "vscode-insiders"
    # "zed-editor-fhs"
  ];

  explorer = [
    "dux-files"
    "yazi"
    "doublecmd"
  ];

  shell = [
    "bash"
    "powershell"
    # "nushell" # TODO: Disabled until its development packages build reliably.
    # "fish"
    # "zsh"
  ];

  coding = [
    "common"
    "github"
    "markup"
    "nix"
    "python"
    "rust"
    "shellscript"
    "typos"
    "typst"
    "zig"
  ];

  media = [
    "kew"
    "freetube"
    "shortwave"
    "celluloid"
    "mpv"
    "cmus"
    "playerctl"
    "foliate"
    "z-library-desktop"
  ];

  launcher = [
    "vicinae"
  ];

  prompt = [
    "starship"
  ];

  terminal = [
    "kitty"
    "ghostty"
    "foot"
    # "warp-terminal"
  ];

  wallpaper = [
    "variety"
  ];

  extra = [
    "fromStable.onlyoffice-desktopeditors"
    "fastfetch"
    "imv"
    "inkscape"
    # "obs-studio"
    "qimgv"
    "qbittorrent-enhanced"
    "via"
    "vial"
  ];

  utilities = [
    "git"
  ];
in {
  packages = {
    ai-agent = ai;
    bar = panel;
    inherit
      ai
      browser
      coding
      editor
      explorer
      extra
      ide
      launcher
      media
      panel
      prompt
      shell
      terminal
      utilities
      wallpaper
      ;
  };
}

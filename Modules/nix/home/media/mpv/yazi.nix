{
  pkgs,
  __,
  terminal,
  mod,
  ...
}: let
  inherit (__.filesystem.access) readFile;
  inherit (__.filesystem.construction) mkPath;
  inherit (__.strings.construction) concat;
  inherit (__.strings.transformation) replaceStrings;
  inherit (pkgs) writeTextDir;

  script = {
    name = "yazi.lua";
    source =
      replaceStrings
      ["@terminalCommand@" "@terminalExecFlag@"]
      (with terminal; [command (wrap.execFlag or "-e")])
      (readFile (mkPath ["Configuration" mod script.name]).store);
  };
  package =
    writeTextDir
    (concat "/" ["share" mod "scripts" script.name])
    script.source;
in
  package.overrideAttrs (prev: {
    passthru = (prev.passthru or {}) // {scriptName = script.name;};
  })

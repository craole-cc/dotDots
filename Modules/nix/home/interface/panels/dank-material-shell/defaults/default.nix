{__}: let
  inherit (__.filesystem.access) readFile;
  inherit (__.strings.construction) fromJSON;
in {
  settings = import ./settings.nix;
  schema = fromJSON (readFile ./settings.schema.json);
  plugins = import ./plugins.nix;
  session = import ./session.nix;
}

{__}: let
  inherit (__.filesystem.access) readFile;
  inherit (__.strings.construction) fromJSON;
  args = {inherit __;};
in {
  plugins = import ./plugins.nix args;
  schema = fromJSON (readFile ./settings.schema.json);
  session = import ./session.nix args;
  settings = import ./settings.nix args;
}

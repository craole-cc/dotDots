{
  host,
  __,
  top,
  ...
}: let
  inherit (__.schema.ui) mkOptions;
in {
  options.${top}.resolved.interface = mkOptions {
    ui = host.interface;
  };
}

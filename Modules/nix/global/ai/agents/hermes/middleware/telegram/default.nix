{__, ...}: let
  inherit (__.filesystem.access) readFile;
  prepare = readFile ./runtime.sh;
in {
  gatewayFragment = prepare;
  prepare-telegram-gateway = prepare;
}

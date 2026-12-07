# {__, ...}: let
#   inherit (__.attrsets) filterAttrs mapAttrs;
#   inherit (__.filesystem) readDir;
# in {
#   importAll = dir: let
#     files = readDir dir;
#     filteredFiles = filterAttrs (name: _: name != "default.nix") files;
#   in
#     mapAttrs (name: file: import "${dir}/${file}") filteredFiles;
# }
import ./cpus.nix

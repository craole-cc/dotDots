# {
#   config,
#   host,
#   icons,
#   inputs,
#   lib,
#   __,
#   pkgs,
#   policies,
#   user,
#   ...
# }: let
#   inherit (__.trivial) isNotEmpty;
#   inherit (__.generators.firefox) mkModule;
#   variant = user.applications.browser.firefox or null;
#   firefox = mkModule {inherit inputs pkgs policies variant;};
# in {
#   # _module.args = {
#   #   browsers = {inherit firefox;};
#   # };
#   imports =
#     [
#       (import ./config.nix {
#         inherit
#           firefox
#           lib
#           __
#           icons
#           host
#           user
#           config
#           ;
#       })
#     ]
#     ++ (
#       with firefox.zen;
#         if isNotEmpty module
#         then [module]
#         else []
#     )
#     ++ [];
# }
# {imports = [./zen.nix];}
{}

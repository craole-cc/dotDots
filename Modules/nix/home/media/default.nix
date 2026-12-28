{
  host,
  __,
  pkgs,
  ...
}: {
  imports = (__.filesystem.traversal.importAllPaths ./.).value;
  home.packages = __.lists.construction.optionals (!(host.interface.headless or false)) (with pkgs; [
    gImageReader
    qbittorrent-enhanced
    yt-dlp
    swaybg
  ]);
}

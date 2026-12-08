{
  lib,
  flatten ? false,
  ...
}: let
  __exports = {
    namespaced = {inherit access construction transformation predicates traversal;};
    flattened = access // construction // transformation // predicates // traversal;
  };

  inherit (lib) filesystem path strings trivial;

  access = {
    inherit (builtins) readFile;
    inherit
      (filesystem)
      readDir
      baseNameOf
      dirOf
      hashFile
      pathType
      readFileType
      resolveDefaultNix
      ;
    inherit (path) splitRoot;
    inherit (strings) fileContents;
    inherit (builtins) storeDir storePath;
  };

  construction = {
    inherit (builtins) path toPath;
    inherit (path) subpath;
    inherit (strings) makeBinPath makeLibraryPath;
  };

  transformation = {
    inherit (path) append removePrefix;
    inherit (strings) makeBinPath makeLibraryPath;
  };

  predicates = {
    inherit (filesystem) isPath pathIsDirectory pathIsRegularFile;

    inherit (path) isAbsolute hasPrefix hasStorePathPrefix;
    inherit (builtins) pathExists;
  };

  traversal = {
    inherit
      (filesystem)
      listFilesRecursive
      locateDominatingFile
      packagesFromDirectoryRecursive
      readDir
      ;
    inherit (trivial) importJSON;
  };
in
  if flatten
  then __exports.namespaced // __exports.flattened
  else __exports.namespaced

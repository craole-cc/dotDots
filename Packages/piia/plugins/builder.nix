{pkgs, ...}: let
  inherit (pkgs) buildNpmPackage fetchurl;
  inherit (pkgs.lib) assertMsg fakeHash;
  inherit (pkgs.stdenvNoCC) mkDerivation;
in
  {
    name,
    version,
    hash,
    scope ? null,
    lockFile ? null,
    npmDepsHash ? null,
    useFakeHash ? false,
    meta ? {},
  }: let
    registryPath =
      if scope == null
      then name
      else "@${scope}/${name}";

    #? Only set `npmDepsHash` when `lockFile != null`; `useFakeHash` provides an
    #? explicit opt-in placeholder during local hash discovery without silently
    #? defaulting to a fake hash in normal builds.
    resolvedNpmDepsHash =
      if lockFile == null
      then null
      else if useFakeHash
      then fakeHash
      else
        assert assertMsg (npmDepsHash != null)
        "Pi package '${name}' (${version}) sets lockFile but is missing npmDepsHash (set useFakeHash = true on first build or pass npmDepsHash)."; npmDepsHash;

    common = {
      pname = name;
      inherit version meta;
      src = fetchurl {
        url = "https://registry.npmjs.org/${registryPath}/-/${name}-${version}.tgz";
        inherit hash;
      };
      sourceRoot = "package";
      installPhase = ''
        runHook preInstall
        mkdir -p "$out"
        cp -r . "$out"
        runHook postInstall
      '';
    };
  in
    #? No lockfile: the tarball is the package. With one, dependencies are
    #? resolved offline and installed inside the store path, because Pi runs
    #? `npm install` for npm and git sources only, never for local paths.
    if lockFile == null
    then mkDerivation (common // {dontBuild = true;})
    else
      buildNpmPackage (common
        // {
          npmDepsHash = resolvedNpmDepsHash;
          postPatch = "cp --no-preserve=mode ${lockFile} package-lock.json";
          npmFlags = ["--ignore-scripts" "--legacy-peer-deps"];
          dontNpmBuild = true;
        })

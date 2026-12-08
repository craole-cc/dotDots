{
  pkgs,
  source,
}: let
  inherit (pkgs) autoPatchelfHook fetchurl importNpmLock nodejs_22 stdenv;
  inherit (pkgs.lib) importJSON mapAttrs optional optionals removePrefix;

  packageJson = importJSON (source + "/packages/coding-agent/package.json");
  catalogPin = importJSON (source + "/nix/model-catalog.json");
  catalog = fetchurl {
    name = "pi-model-catalog.json";
    url = "https://pi.dev/api/models/revisions/${catalogPin.revision}?types=chat,image,classifier";
    sha256 = removePrefix "sha256-" catalogPin.revision;
  };

  # Keep the workspace and its node_modules together: npm's workspace links
  # and Node's dependency resolution depend on their relative locations.
  workspace = stdenv.mkDerivation {
    pname = "pi-workspace";
    inherit (packageJson) version;
    src = source;
    npmDeps = importNpmLock {npmRoot = source;};
    npmRebuildFlags = ["--ignore-scripts"];
    nativeBuildInputs =
      [nodejs_22 importNpmLock.npmConfigHook]
      ++ optional stdenv.hostPlatform.isLinux autoPatchelfHook;
    buildInputs = [nodejs_22] ++ optionals stdenv.hostPlatform.isLinux [stdenv.cc.cc.lib pkgs.libcap_ng pkgs.libxcb];
    dontStrip = true;

    buildPhase = ''
      runHook preBuild
      node packages/ai/scripts/hydrate-model-catalog.ts ${catalog}
      npm run build:offline
      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      mkdir -p "$out/lib/pi-workspace"
      cp -a . "$out/lib/pi-workspace/"
      runHook postInstall
    '';

    doInstallCheck = true;
    installCheckPhase = ''
      runHook preInstallCheck
      mkdir -p "$TMPDIR/consumer/node_modules/@earendil-works"
      for entry in chord:chord pi-telemetry:telemetry pi-ai:ai pi-durable:durable pi-agent-core:agent pi-coding-agent:coding-agent pi-tui:tui; do
        name="''${entry%%:*}"
        directory="''${entry#*:}"
        ln -s "$out/lib/pi-workspace/packages/$directory" "$TMPDIR/consumer/node_modules/@earendil-works/$name"
      done
      cd "$TMPDIR/consumer"
      node --input-type=module <<'NODE'
      for (const name of [
        'chord', 'pi-telemetry', 'pi-ai', 'pi-durable',
        'pi-agent-core', 'pi-coding-agent', 'pi-tui',
        'chord/http', 'pi-durable/storage/jsonl/node',
      ]) await import(`@earendil-works/''${name}`);
      NODE
      runHook postInstallCheck
    '';
  };

  packagePaths = {
    chord = "chord";
    telemetry = "telemetry";
    ai = "ai";
    durable = "durable";
    agent-core = "agent";
    coding-agent = "coding-agent";
    tui = "tui";
  };

  packageNames = {
    chord = "chord";
    telemetry = "pi-telemetry";
    ai = "pi-ai";
    durable = "pi-durable";
    agent-core = "pi-agent-core";
    coding-agent = "pi-coding-agent";
    tui = "pi-tui";
  };
in
  mapAttrs (name: directory:
    pkgs.runCommand "${packageNames.${name}}-${packageJson.version}" {
      passthru = {inherit workspace;};
    } ''
      mkdir -p "$out/lib/node_modules/@earendil-works"
      ln -s ${workspace}/lib/pi-workspace/packages/${directory} "$out/lib/node_modules/@earendil-works/${packageNames.${name}}"
    '')
  packagePaths

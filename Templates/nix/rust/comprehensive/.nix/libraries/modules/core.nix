{lib}: let
  inherit
    (lib.attrsets)
    attrNames
    attrValues
    isAttrs
    listToAttrs
    ;
  inherit
    (lib.lists)
    concatMap
    foldl'
    optionals
    reverseList
    toList
    unique
    ;
  inherit (lib.meta) project;
  inherit
    (lib.packages)
    mkAI
    mkCommon
    mkDatabase
    mkExtra
    mkFormatter
    mkPkgsPerSystem
    mkRust
    mkWeb
    ;
  inherit (lib.shells) testVariant toVariantJSON;

  #╔═══════════════════════════════════════════════════════════╗
  #║ Getters                                                   ║
  #╚═══════════════════════════════════════════════════════════╝
  safeGet = {
    module,
    keys,
    default,
    pred ? (_: true),
  }: let
    tryKey = acc: key:
      if acc != null
      then acc
      else if module ? ${key} && pred module.${key}
      then module.${key}
      else null;
    found = foldl' tryKey null keys;
  in
    if found != null
    then found
    else default;

  #╔═══════════════════════════════════════════════════════════╗
  #║ Collectors                                                ║
  #╚═══════════════════════════════════════════════════════════╝
  #? Returns an attrset of named derivations (deduped by pname/name).
  collectPackages = {
    selector,
    modules,
  }: let
    normalizeName = pkg:
      pkg.pname or (pkg.name or (
        throw "collectPackages: derivation missing pname and name"
      ));

    #? selector may return an attrset OR a list — normalise to list.
    flatten = v:
      if isAttrs v
      then attrValues v
      else toList v;
  in
    listToAttrs (
      map
      (pkg: {
        name = normalizeName pkg;
        value = pkg;
      })
      (unique (concatMap (m: flatten (selector m)) modules))
    );

  # Returns an attrset, last writer wins (ordered = highest-priority module last).
  collectAttrs = {
    selector,
    modules,
  }:
    foldl'
    (merged: m: merged // (selector m))
    {}
    modules;

  collectMessages = {
    selector,
    modules,
  }:
    concatMap
    (
      msg:
        optionals
        ((selector msg) != null)
        (toList (selector msg))
    )
    modules;

  collectModules = {
    modules,
    priority ? attrNames modules,
  }: let
    prioritized =
      map
      (
        module:
          modules.${
            module
          } or (
            throw "collectModules: unknown module '${module}'"
          )
      )
      priority;
    #? highest-priority module is last → wins in foldl'
    ordered = reverseList prioritized;
    all = modules;
  in {inherit all priority prioritized ordered;};

  #╔═══════════════════════════════════════════════════════════╗
  #║ Selectors                                                 ║
  #╚═══════════════════════════════════════════════════════════╝
  packageSelector = module: let
    raw = safeGet {
      inherit module;
      keys = ["packages" "pkgs"];
      default = [];
      pred = _: true;
    };

    unwrap = v:
      if isAttrs v && v ? all && isAttrs v.all
      then v.all
      else v;
    normalised = unwrap raw;
  in
    if isAttrs normalised
    then attrValues normalised
    else toList normalised;

  binarySelector = module: let
    raw = safeGet {
      inherit module;
      keys = ["binaries" "bin" "commands"];
      default = {};
      pred = isAttrs;
    };
    isWrapped = raw ? all && isAttrs raw.all;
  in
    if isWrapped
    then raw.all
    else raw;

  variableSelector = module:
    safeGet {
      inherit module;
      keys = ["variables" "env" "environment"];
      default = {};
      pred = isAttrs;
    };

  configurationSelector = module: let
    raw = safeGet {
      inherit module;
      keys = ["configuration" "cfg" "variant"];
      default = {};
      pred = isAttrs;
    };
  in
    if raw ? final && isAttrs raw.final
    then raw.final
    else raw;

  messageSelector = module:
    safeGet {
      inherit module;
      keys = ["messages" "shellHook" "shellHookParts"];
      default = null;
      pred = _: true;
    };

  mkModules = {
    inputs,
    pkgs,
    variant ? testVariant {},
  }: let
    collected = collectModules {
      priority = [
        "formatting"
        # "rust"
        # "ai"
        # "web"
        "database"
        "extra"
        "common"
      ];
      modules = {
        # ai = mkAI {inherit pkgs variant;};
        common = mkCommon {inherit pkgs variant;};
        database = mkDatabase {inherit pkgs variant;};
        extra = mkExtra {inherit pkgs variant;};
        formatting = mkFormatter {inherit inputs pkgs variant;};
        # rust = mkRust {inherit pkgs variant;};
        # web = mkWeb {inherit pkgs variant;};
      };
    };
    modules = collected.all;

    #╔═══════════════════════════════════════════════════════════╗
    #║ Derived Collections                                       ║
    #╚═══════════════════════════════════════════════════════════╝
    packages = collectPackages {
      selector = packageSelector;
      modules = collected.prioritized;
    };
    eval = attrValues packages;

    binaries = collectAttrs {
      selector = binarySelector;
      modules = collected.ordered;
    };

    variables =
      {
        PROJECT_PATH = toString project.path;
        PROJECT_NAME = project.name;
      }
      // collectAttrs {
        selector = variableSelector;
        modules = collected.ordered;
      }
      // foldl'
      (merged: m: merged // (toVariantJSON (configurationSelector m)))
      {}
      collected.ordered;

    messages = collectMessages {
      selector = messageSelector;
      modules = collected.prioritized;
    };
  in {
    inherit
      lib
      pkgs
      project
      modules
      packages
      eval
      binaries
      variables
      messages
      ;
    inherit (modules.formatting) formatter;
    configuration = variant;

    legacyPackages = mkPkgsPerSystem {inherit inputs;};
  };
in {
  inherit
    collectModules
    collectPackages
    collectAttrs
    collectMessages
    mkModules messageSelector
    ;
}

{__, ...}: let
  meta = let
    doc = ''
      Module Evaluation and System Generation

      Provides the orchestration layer for turning discovered hosts, resolved
      flake inputs, generated package sets, and assembled module lists into
      fully evaluated system configurations.

      This file is responsible for three major tasks:

      1. Evaluating NixOS/Darwin host systems via `evalModules` (`mkSystems`).
      2. Evaluating standalone Home Manager hosts via
         `home-manager.lib.homeManagerConfiguration` (`mkHomes`).
      3. Composing both into the final host-derived flake outputs (`mkHosts`),
         and generating per-system flake-style output matrices (`mkFlake`).

      ## Host routing

      Every host in `schema.hosts` declares a `class` (default `"nixos"`).
      `class` decides which builder owns the host and, in turn, which
      top-level flake output it lands under:

        class            | builder     | output key
        -----------------|-------------|----------------------
        "nixos" (default)| mkSystems   | nixosConfigurations
        "darwin"         | mkSystems   | nixosConfigurations * #TODO: We need darwinConfigurations
        "home-manager"   | mkHomes     | homeConfigurations

      * Darwin hosts still flow through `mkSystems`/`evalModules` today - see
        the `class == "darwin"` branch there for the `system.build.toplevel`
        exposure. A dedicated `darwinConfigurations` output is a natural
        follow-up once `nix-darwin`'s own top-level builder is wired in the
        same way `mkHomes` wires `homeManagerConfiguration`.

      `mkSystems` and `mkHomes` each filter `schema.hosts` down to the hosts
      they own, so a host only ever appears under exactly one output. Neither
      function needs to know the other exists - `mkHosts` is the only place
      that composes them, and `flake.nix` never sees the split at all.
    '';
    functions = {
      inherit derivedValueType derivedValueAttrs;
      attrsOfDerivedValue = derivedValueAttrs;
    };
    exports = {
      local = functions;
      store = {
        types.combinators = {inherit derivedValueType derivedValueAttrs;};
      };
    };
  in {inherit doc exports functions;};
  inherit (__.attrsets.predicates) isDerivation;
  inherit (__.lists.predicates) all;
  inherit (__.options.construction) mkOptionType;
  inherit (__.types.combinators) attrsOf listOf;
  inherit (__.types.predicates) isAttrs isList;
  inherit (__.types.primitives) anything;

  derivedValueType = mkOptionType {
    name = "derived module output";
    description = "recursively merged module output with concatenated lists";
    check = _value: true;
    merge = location: definitions: let
      values = map (definition: definition.value) definitions;
      isPlainAttrs = value:
        isAttrs value
        && !(isDerivation value)
        && !(value ? _type)
        && !(value ? outPath)
        && !(value ? __toString);
    in
      if all isPlainAttrs values
      then (attrsOf derivedValueType).merge location definitions
      else if all isList values
      then (listOf anything).merge location definitions
      else anything.merge location definitions;
  };

  derivedValueAttrs = attrsOf derivedValueType;
in
  meta.exports.local
  // {
    __docs = meta.doc;
    __rootAliases = meta.exports.store;
  }

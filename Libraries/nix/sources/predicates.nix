{
  __,
  __defaults,
  ...
}: let
  __doc = ''
    Input Source Resolution

    Parses the raw flake to extract, normalize, and categorize its inputs.
    It maps arbitrarily named external flake inputs to a canonical internal
    format to ensure downstream derivations are predictable.

    Also provides lock file predicates for querying persisted input metadata
    purely, without evaluating the flake.
  '';
  functions = {inherit lockFileHas;};
  __exports = {
    internal = functions;
    external = functions;
  };
  inherit (__.filesystem.access) readFile;
  inherit (__.lists.predicates) any;
  inherit (__.attrsets.access) attrValues;
  inherit (__.strings.predicates) hasInfix;
  inherit (__.strings.construction) fromJSON;
  inherit (__.content.emptiness) isNotEmpty;

  /**
  Checks whether any input in a flake lock file matches a given field/value.

  Reads the lock file purely (no flake evaluation) and searches all nodes
  for a match. Supports exact and fuzzy (infix) matching.

  # Type
  ```nix
  lockFileHas :: { path? :: Path, field :: String, value :: String, fuzzy? :: Bool } -> Bool
  ```

  # Examples
  ```nix
  lockFileHas { field = "owner"; value = "numtide"; }
  # => true (if any input is owned by numtide)

  lockFileHas { field = "repo"; value = "treefmt"; fuzzy = true; }
  # => true (if any input repo contains "treefmt")

  lockFileHas { path = /my/flake; field = "owner"; value = "numtide"; }
  # => true (checks a specific flake path)
  ```
  */
  lockFileHas = {
    path ? null,
    field,
    value,
    fuzzy ? false,
  }: let
    store =
      if isNotEmpty path
      then path
      else __defaults.paths.repo.src.store;
    lock = fromJSON (readFile (store + "/flake.lock"));
    nodes = attrValues lock.nodes;
    matches = v:
      if fuzzy
      then hasInfix value v
      else v == value;
  in
    any (n: matches ((n.locked or {}).${field} or "")) nodes;
in
  __exports.internal
  // {
    inherit __doc;
    __rootAliases = __exports.external;
  }

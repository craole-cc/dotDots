# Library Style

This guide covers the style that shows up in `Libraries/nix`.

`Libraries/nix` is the repo’s reusable Nix foundation, so library code should
look like a small, structured standard library rather than a loose bundle of
helpers.

## Typical characteristics

Library code in `Libraries/nix` tends to be:

- highly decomposed into small modules
- documented with long-form docstrings
- exported through a structured `__rootAliases` surface
- tested inline with `__tests`
- validated with helper predicates before doing real work

## Module doc

Every module opens with a heading, its layer, and its dependencies:

```md
# Aggregation [Layer 1]

Attribute-set merging, from shallow pairwise merges to configurable deep
merges.

# Dependencies

- `attrsets.access`       - attrNames
- `attrsets.construction` - listToAttrs
```

The layer number is a per-domain rung in the data-to-behaviour ladder, defined
in `../layers.md`. Pick the rung before writing the doc; a module may import its
own rung or lower inside the domain. The legacy `<Title> (Layer N).` plus
`Depends on:` form is converted as modules are touched.

## Function docstrings

Exported functions use ordered sections, skipping any that do not apply:

1. `# Input` - accepted shapes, `>` for each shape and a `:` for its fields
2. `# Decisions` - how inputs are interpreted and validated
3. `# Output` - what comes back
4. `# Caveats` - limits and surprises
5. `# Dependencies` - module path and functions used
6. `# Type` - pseudo-signature with `::`, named record args for reused shapes
7. `# Examples` - a call, then its evaluated result

Keep the summary sentence first and plain; mention guards or defaults in a
second paragraph.

## Example: constructor with validation

```nix
mkBool = {
  field,
  trueKey,
  falseKey,
  set,
}:
  if !isString field then throw "field must be a string"
  else if !isString trueKey then throw "trueKey must be a string"
  else if !isString falseKey then throw "falseKey must be a string"
  else if trueKey == falseKey then throw "keys must be different"
  else {
    ${trueKey} = withFlag { inherit field set; };
    ${falseKey} = withoutFlag { inherit field set; };
  };
```

What this shows:

- explicit named record args
- guard clauses before the real result
- caller-controlled output keys
- no silent coercion

## Library export shape

Library modules expose several surfaces together:

- `__docs` from `meta.doc`
- `__rootAliases` from `meta.exports.alias`
- `__tests` from an inline `runTests` call
- the functions themselves through `meta.exports.local`

Functions live in a `meta = { doc; functions; exports; }` block; `modules.md`
shows the `in` clause that merges the local exports with those surfaces. This
keeps the library discoverable and makes the public API visible in one place.

## Library behavior to prefer

- validate inputs before constructing outputs
- prefer explicit dependency injection over hidden globals
- keep helper functions close to the logic that uses them
- make transformation steps visible and composable
- use `tree.store.*` for repo-aware paths

## What to avoid

- sprawling utility files with unrelated helpers
- silent fallbacks that hide invalid inputs
- exporting only one deep implementation detail when a small public API would be
  clearer
- duplicating data that belongs in `API/nix`

# Module Layers

Every non-leaf module states its layer in the module doc:

```md
# Aggregation [Layer 1]
```

The number is a rung in the owning domain's data-to-behaviour ladder. It is not
a global stack: `applications` uses 0 through 5, `filesystem` and `content`
only use 1, `attrsets` uses 0 and 1, and `modules/core` only uses 3. A domain
declares the subset it needs, so a missing rung means the domain has nothing at
that level.

## The ladder

| Layer | Role                                                                                               |
| ----- | -------------------------------------------------------------------------------------------------- |
| 0     | Data and registries: static records plus normalization and lookup, no domain behaviour beyond that |
| 1     | Leaf primitives and predicates: depend only on other domains or same-rung helpers                  |
| 2     | Classifiers over domain values: predicates and membership tests built on layer 1                   |
| 3     | Builders, resolvers and composition: produce domain values or partitions                           |
| 4     | Policy and selection surfaces: enums, filters, user-facing choices                                 |
| 5     | Runtime operations: orchestration over already-resolved values                                     |

Where each rung appears today:

- 0: `applications.registry`, `attrsets.registry`
- 1: `applications.primitives`, `attrsets.access`, `attrsets.aggregation`,
  `attrsets.generators`, `attrsets.predicates`, `attrsets.resolution`, `attrsets.transformation`, `content.emptiness`, `content.fallback`,
  `filesystem.primitives`, `filesystem.predicates`, `lists.construction`,
  `sources.registry.types`
- 2: `applications.predicates`
- 3: `applications.selection`, `applications.queries`, `applications.groups`,
  `examples.library`, `modules.core.hardware`, `modules.core.software`,
  `modules.core.style`, `styles.catppuccin`, `styles.cursors`, `styles.icons`,
  `styles.opacity`, `styles.themes`
- 4: `applications.enums`, `applications.filters`, `styles.enums`
- 5: `applications.runtime`

## Choosing a layer

- Take the lowest rung that fits. A module that only reads, checks, or merges
  values is layer 1, even when it exports many functions; `attrsets.aggregation`
  qualifies.
- A module that produces values other modules consume as built results takes the
  rung of those results. `applications.selection` is layer 3 because its
  partitions are treated as built sets, not because of what it imports.
- Data modules stay at 0 and avoid growing merge or defaulting logic. Move that
  logic to a utility module instead.
- Layer 1 modules may import helpers from other domains freely; the constraint
  applies inside the domain.

## Import direction

Within a domain, a module may import its own rung or a lower one. Higher rungs
import lower ones, never the reverse:

- `applications.filters` (4) imports `groups` (3), `queries` (3), `selection`
  (3), `primitives` (1).
- `applications.runtime` (5) imports `registry` (0) and `primitives` (1).
- `styles.enums` (4) imports the registry (0) and `lists.construction`.

Cross-domain imports are unrestricted, since another domain has its own ladder.
Same-rung imports are expected; both modules sit on the same rung, so do not
raise one to break the tie.

Many modules still carry the legacy doc form and have no declared rung. Treat
those as same-rung siblings until you label them, and do not use an unlabelled
module to justify raising a rung.

## Documenting the layer

Module docs open with a heading and close with a dependency list:

```md
# Aggregation [Layer 1]

Attribute-set merging, from shallow pairwise merges to configurable deep
merges.

# Dependencies

- `attrsets.access`       - attrNames
- `attrsets.construction` - listToAttrs
```

The older `<Title> (Layer N).` plus `Depends on:` form is legacy from
`mkModuleExports`. Convert it when you touch a module. Either way, the number
must match this guide, and the dependency list names the module path and the
functions used.

When you add a module, pick its rung before writing the doc, then check that its
imports stay at or below that rung inside its domain.

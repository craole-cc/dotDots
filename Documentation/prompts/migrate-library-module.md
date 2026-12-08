# Migrate one library module to the current style

Send the block as the prompt. Include a target if you have one, for example

```md
Execute this [prompt](Documentation/prompts/migrate-library-module.md) for [module](Libraries/nix/attrsets/transformation.nix)
```

otherwise it asks for one. Paths in that example are relative to the repository top level.

`````text
# Migration Prompt **STRICT SCOPE ENFORCED**

You MAY ONLY read the files explicitly listed below, plus the plan-first skill
file. Do not search or browse the repository for more context, examples, or
documentation. If you cannot continue without another file (for example to
diagnose a failing test), name it, say why, and wait for my approval.

## Code fences (applies to every reply)

When the content you are showing contains a ``` fence (a whole file, a prompt,
Markdown, or a Nix doc string with examples), the outer fence MUST use four
backticks. If the content already contains a four-backtick fence, use five.
The outer fence must always be longer than any fence inside it.

Correct:

````markdown
# Example

```nix
{a = 1;}
```
````

Never open the outer block with three backticks in this case: the first inner
fence closes it and the rest renders broken. This is for display only; do not
add an outer fence to files you write, or change the fences already in them.

## Task

Migrate one Libraries/nix module to the current module style.

The target module path (TARGET) is either the one I included in my message
(for example `... for Libraries/nix/attrsets/transformation.nix`, or a short
form like `for attrsets/transformation`) or, when I gave none, whichever path
I answer with after you ask. If I gave none, ask for it and wait; do not assume
a path.

Resolve paths against the repository top level, which you find with
`git rev-parse --show-toplevel`; use `$DOTS` only when it is set and points at
the same work tree. Never assume a fixed absolute checkout path. A path without
a leading `/` or `~` is relative to that top level, and a short domain/file
form like `attrsets/transformation` means
`Libraries/nix/attrsets/transformation.nix`. Run commands from the top level
and derive DOMAIN and MODULE from TARGET (for
`Libraries/nix/attrsets/aggregation.nix` that is `attrsets.aggregation`);
every other instruction is fixed.

Read first (AND ONLY THESE FILES):

- TARGET
- Documentation/nix/style/libraries.md
- Documentation/nix/layers.md
- Documentation/nix_module.md
- Reference shapes:
  - Libraries/nix/content/emptiness.nix
  - Libraries/nix/content/fallback.nix
  - Libraries/nix/attrsets/access.nix
  - Libraries/nix/attrsets/aggregation.nix
- git status --short --branch

Then follow the repo plan-first skill: report repo state, restate scope, plan,
and proposed commit message, and wait for my approval before editing.

The plan must cover:

- the layer rung you choose for this module and why (layers.md), plus the
  module's `# Dependencies` table;
- the exported function list and the aliases you keep (never invent aliases);
- any stale tests, broken doc blocks, or latent bugs you find, and how you
  will handle them.

After approval, migrate without changing behaviour:

1. Wrap the module in:

   ```nix
   meta = let
     doc = ''…'';
     functions = {inherit …;};
     exports = { local = functions; alias = { … }; };
   in {inherit doc exports functions;};
   ```

   Keep any existing root alias values under `meta.exports.alias`.
2. Module doc: `# <Title> [Layer N]`, a short description, the function list,
   and `# Dependencies` as `module - functions` lines.
3. Function docstrings: ordered sections Input, Decisions, Output, Caveats,
   Dependencies, Type, Examples; skip ones that do not apply. Use a `>` shape
   then `: fields` for Input; named `Input` records under `# Type` when a shape
   repeats. For Examples, put the full call in the bullet and only the result in
   the nix block. Evaluate every example and make the text match what the code
   really does; never claim you evaluated one without running it. Type
   signatures match how the function is called; use an Input record only when
   the function takes one.
4. End with

   ```nix
   meta.exports.local
   // {
     __docs = meta.doc;
     __rootAliases = meta.exports.alias;
     __tests = let
       inherit (__.debug.assertions) mkTest;
       inherit (__.debug.runners) runTests;
     in
       runTests { … };
   }
   ```

   Move test-only inherits into that let; keep `__moduleRef` and any
   `debug = mkModuleDebug __moduleRef;` binding.
5. Keep every function body, exported name, alias, and existing test case.
   Changes are limited to module structure, docs, formatting, and the test
   corrections allowed in step 6. Repair malformed doc blocks (bad fences,
   `# Inputs`, `>` in Type) while you are there.
6. If a test fails, diagnose before editing code. Stale expectations (wrong
   input shape, superseded behaviour) may be corrected with a note in the
   report; a real bug needs my approval before you change behaviour.
7. If you give a layer to a module that is missing from "Where each rung
   appears today" in `Documentation/nix/layers.md`, add it there and run
   `nix fmt -- --fail-on-change` on that file (the repo formatter).

Verify:

- `nix-instantiate --parse TARGET`
- `nix fmt -- --fail-on-change TARGET` (the repo formatter: statix, alejandra,
  typos and friends). Always pass TARGET so unrelated files stay untouched. If
  it reports changes, review the diff, keep them, and re-run until nothing
  changes.
- `nix eval --impure --json --expr` with

  ```nix
  let
    flake = builtins.getFlake (toString ./.);
    lib = import ./. {inherit (flake) inputs;};
    module = lib.libraries.default.DOMAIN.MODULE;
  in {
    tests = module.__meta.tests;
    docs = module.__meta.docs.available;
    aliases = module.__meta.aliases;
  }
  ```

  Expect docs true, failed 0, and the expected aliases.

Then commit `Update <domain>/<file>.nix to match library style` with a body
explaining what changed and any test or doc corrections, push to `origin/main`,
and report the commit, checks, and anything still legacy.

Stage only TARGET and, if you edited it, Documentation/nix/layers.md. Never
commit any other file, even in a separate commit. If the
branch is not main, those files had changes before you started, there are
unpushed commits that are not yours, or the push is rejected, stop and tell me.
Do not rebase, stash, or force-push.
`````

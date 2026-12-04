# dotDots

Personal dotfiles and system configuration. One repo, three platforms: NixOS
and nix-darwin through flakes, everything else through the plain shell loader.

- **Windows**: Git Bash or PowerShell, driven by `.dotsrc`.
- **Linux**: NixOS with flakes. Non-NixOS hosts can use Nix, Home Manager, or
  `.dotsrc` without the flake.
- **macOS**: nix-darwin and Home Manager. Declared but not yet deployed.

The goal stays the same: efficiency, portability, and simplicity across devices.
Fork it, trim what you do not use.

## What is in here

| Path             | What it holds                                                                       |
| ---------------- | ----------------------------------------------------------------------------------- |
| `API/nix/hosts/`   | One directory per machine. Add a directory, get a `nixosConfiguration`.               |
| `Libraries/`     | Reusable code: the Nix library, POSIX/bash/nushell/PowerShell/Python/Rust helpers.   |
| `Modules/nix/`   | NixOS and Home Manager modules, split into `core`, `home`, and `global`.              |
| `Packages/`      | Package sets and wrappers.                                                            |
| `Configuration/` | Program configuration: shells, editors, terminals, panels, window managers.          |
| `Environment/`   | Shell bootstrap that `.dotsrc` sources.                                              |
| `Templates/`     | `nix flake init` starting points.                                                    |
| `Tests/`         | Nix, POSIX shell, Python, and PowerShell checks.                                     |
| `Documentation/` | Notes, hardening guides, and tool references.                                       |

The Nix library is the load-bearing piece: it assembles itself from
`Libraries/nix/` at evaluation time, so `lib.libraries.default.<group>` is a
typed namespace with metadata attached to every function. `flake.nix` is a thin
wrapper over it.

## Features

- **Discovered hosts.** No manual wiring per machine. `API/nix/hosts/<name>/`
  declares identity, hardware, and modules; the schema picks it up and routes it
  by `class` into `nixosConfigurations`, `darwinConfigurations`, or
  `homeConfigurations`.

- **Output groups.** `mkFlake` builds two groups, `configurations` and
  `utilities`, each with its own `enable` flag. Disable either in `flake.nix`
  and the flake stops emitting those outputs; anything else you pass inside a
  group is forwarded to the matching builder, so host, paths, top-level name,
  and inputs can be overridden the same way `nixpkgs.lib` overrides work.

  ```nix
  lib.libraries.default.modules.construction.mkFlake lib {
    configurations.enable = true;
    utilities.enable = true;
  }
  ```

- **Dev shells per host.** `nix develop .#QBX-dev` and friends: `core`,
  `default`, `dev`, `extras`, `fmt`, `full`, `media`.

- **Templates.** `nix flake init -t` with `default`, `common`, `dev`, `media`,
  `rust`, `rustspace`.

- **Formatting and linting in the checks.** One `treefmt` tree drives the
  whole repo: Nix (alejandra and statix), shell (shfmt and shellcheck), Python
  (ruff), Lua (stylua), TOML (tombi), Typst (typstyle), plus typos. See
  [Configuration/treefmt](./Configuration/treefmt).

## Getting started

Clone to a fixed path, since the config bakes it in (`$DOTS`, default
`$HOME/.dots`):

```sh
DOTS="$HOME/.dots"
git clone "https://github.com/craole-cc/dotDots.git" "$DOTS"
cd "$DOTS"
```

### Non-NixOS systems

Dependencies: `bash` and POSIX userland. On Windows, install Git for Windows and
use Git Bash; consider [Windows Terminal](https://apps.microsoft.com/detail/9n8g5rfz9xk3)
for a better experience.

Point the shell at the loader in `$HOME/.profile`:

```sh
#| Initialize DOTS
# shellcheck disable=SC1091
DOTS="$HOME/.dots"
export DOTS
[ -f "$DOTS/.dotsrc" ] && . "$DOTS/.dotsrc"
```

Make sure `$HOME/.bashrc` sources that profile:

```sh
#| Initialize Profile
# shellcheck disable=SC1091
[ -f "$HOME/.profile" ] && . "$HOME/.profile"
```

Then log out and back in. `.dotsrc` loads `Environment/posix/dots.sh`, which
resolves `$DOTS`, registers the library and script paths, and exports the
`DOTS_*` variables every other command expects. PowerShell and Nushell users get
the same treatment through the branches at the bottom of `.dotsrc`.

### NixOS systems

Dependencies: a flake-enabled Nix, `sudo`, and flakes enabled in
`/etc/nix/nix.conf`. Rebuild against the host directory directly; the path
resolves from wherever the repo lives:

```sh
sudo nixos-rebuild switch --flake "$DOTS#QBX"
```

List the available hosts with:

```sh
nix eval .#nixosConfigurations --apply builtins.attrNames
```

To add a machine, copy an existing host directory (Victus is the current
reference) and edit it:

```sh
cp -r API/nix/hosts/Victus API/nix/hosts/MyHost
```

Each host declares `class`, `system`, hardware facts, and its own imports. The
`class` decides which builder owns it and which output it lands under: `nixos`
goes to `nixosConfigurations`, `darwin` to `darwinConfigurations`, and
`home-manager` to `homeConfigurations`. `TheOracle` is the reference for a
standalone Home Manager host, `Victus` for a full NixOS one.

## Everyday commands

```sh
nix flake check            # evaluate every output and run the tests
nix fmt                     # format the whole tree
nix develop                 # drop into the default dev shell
nix flake init -t           # scaffold a template
```

`nix flake check` is the gate for pull requests; it evaluates every output and
builds the formatting check. There is no CI workflow in the repo yet, so run it
locally before pushing.

## Contributing

Pull requests are welcome. For major changes, open an issue first so the scope
gets agreed before code.

Guidelines:

- Keep it working on Windows, Linux, and macOS, and on the non-NixOS path.
- Update or add tests for behaviour changes. `Tests/` has the patterns.
- Prefer the Nix library over a one-off helper; if you write a helper more than
  twice, promote it into `Libraries/`.
- Run `nix fmt` and `nix flake check` before pushing.
- Fix lint findings in the code. Suppressing a check is the exception and needs
  a reason in the config next to it.

## License

Dual licensed, at your option:

- [Apache License 2.0](./LICENSE-APACHE)
- [MIT License](./LICENSE-MIT)

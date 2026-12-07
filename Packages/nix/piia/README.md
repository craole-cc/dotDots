# Pi Workspace Packages

The system package overlay exposes the pinned Pi workspace as
`pkgs.pi-workspace`. Its attributes are `chord`, `telemetry`, `ai`, `durable`,
`agent-core`, `coding-agent`, and `tui`. The existing Pi CLI and launcher use
their own configuration.

Each attribute provides its JavaScript package under
`lib/node_modules/@earendil-works/`. A JavaScript project needs to link or
install that scoped package into its own `node_modules` for Node's module
resolver to find it. For example, a Nix-generated development environment can
link `${pkgs.pi-workspace.ai}/lib/node_modules/@earendil-works/pi-ai` as
`node_modules/@earendil-works/pi-ai` in the project.

All seven packages share a build of the complete upstream workspace and its npm
dependencies. This keeps workspace dependency resolution intact, at the cost of
a large shared Nix store closure.

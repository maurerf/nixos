# Nix systems

Personal flake for `m2-macbook-air` (nix-darwin) and `vps` (NixOS mail server).
Start with the [knowledge index](docs/README.md) for configuration relationships,
deployment, recovery and maintenance decisions.

Agent work uses Claude Code and starts in the home repo. Home holds the shared
rules and the code review before push (`/mattpocock-skills:code-review`).
[AGENTS.md](AGENTS.md) defines the nixos contribution rules and review checklist;
[/update-flake](.claude/skills/update-flake/SKILL.md) guides input updates, and
planning runs through wayfinder maps on the [issue tracker](docs/agents/issue-tracker.md). Ordinary changes
need a focused diff and relevant validation, not new planning or audit files.
The completed checkup is [historical reference](docs/archive/01-checkup/README.md),
not the workflow for new work.

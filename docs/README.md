# Knowledge index

Read only what the task needs:

- [Architecture](architecture.md): where configuration lives and how hosts share it.
- [Validation and deployment](deployment.md): checks, host acceptance, generation recovery and the `desktop-pc` bare-metal install.
- [VPS recovery and maintenance](vps-recovery.md): SSH access/troubleshooting, backup, mail state, secrets and legacy recovery.
- [Decisions and limitations](decisions.md): reasons, retained policies and scoped historical exceptions.
- [Fredy hosting plan](fredy-hosting-plan.md): agreed requirements and design record for the VPS apartment-search service.
- [Fredy operations](fredy.md): staged first login, DNS, Telegram, dated search investigations and the pagination candidate.
- [T9A tutor app](t9a-tutor.md): the T9A tutor web app on the VPS: package source, API key, content, activation and checks.
- [gfh-game](gfh-game.md): the static browser game on the VPS: package source, shared password and checks.
- [Issue tracker](agents/issue-tracker.md): `gh` conventions and wayfinder map operations for agents.
- [Domain docs](agents/domain.md): where agent skills find the glossary and record decisions.
- [Completed checkup archive](archive/01-checkup/README.md): original evidence and its provenance.
- [Completed Homebrew migration](archive/02-homebrew-migration/README.md): Mac inventory, feasibility grades and formula cutover record.

Nix files define declared configuration. These pages own operational context and
procedures; [repository skills](../README.md) own task workflows. Update the page
that owns a changed fact rather than copying it elsewhere. Observations describe
only their dated source, never an assurance of today's runtime state.

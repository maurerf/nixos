# Repository rules

The shared rules (worktrees, branches and PRs, review before push, shell use,
times) are in home's `AGENTS.md`. This file holds only the nixos rules.

Read the configuration and [knowledge](docs/README.md) relevant to the task;
do not load the entire knowledge base or archive by default.

- Keep reusable settings in `modules/`, host settings in `machines/` and
  `profiles/`, and Linux-only modules out of Darwin imports. Follow existing
  two-space Nix style; avoid unrelated formatting.
- Preserve state versions unless an intentional migration is requested and
  documented.
- For Nix changes, read [architecture](docs/architecture.md), find the affected
  hosts through imports and make the smallest useful change. Validate them per
  [select checks](docs/deployment.md#select-checks) and report unavailable
  native platforms. A configuration edit never implies activation approval.
- Documentation-only changes need link/content/diff checks, no builds.
- Update directly affected knowledge as part of completing a change; keep one
  canonical home per fact and link instead of copying. Nix is authoritative for
  declarations; knowledge owns context and procedures; skills own task
  workflows. Date/source runtime observations separately.
- When correcting or consolidating documentation, preserve historical records,
  meaningful decisions, failures and scoped waivers; never turn an old exception
  into standing approval. Ask when a material claim cannot be established, and
  do not inspect production merely to refresh documentation.
- No PRD, stories, separate validation document or command log is required by
  default. Summarize checks in the PR; retain detailed evidence only when needed
  for recovery or consequential decisions.
- Follow [deployment approval and recovery boundaries](docs/deployment.md#deployment).
  Historical waivers grant no permission for future work.

## Activation and the VPS

Parallel sessions activate on the same machines, and every activation replaces
the whole system with one commit's tree.

- Before you give Felix an activation command for a workstation, `git fetch`
  and compare the running `nixos-version --configuration-revision` with the
  candidate. If `main` moved past the branch base, rebase on `main` (or merge
  it), rebuild, and activate that commit. After a merge, check that the
  machine runs `main`. An activation of a stale branch rolls back the work
  that other sessions activated.
- Before a VPS deploy, read `nixos-version --configuration-revision` and
  compare `/run/current-system` with `/nix/var/nix/profiles/system`. A
  `nixos-rebuild test` activation does not show in the selected profile. If
  the active system is a branch commit, ask its owner through ListAgents and
  SendMessage, and deploy a candidate that contains that commit. Check with a
  unit-file store-path diff that the relevant service does not restart.
- From `desktop-pc`, `ssh -o BatchMode=yes fdm@mail.maurerf.com` works, but
  `sudo` on the VPS needs Felix's password. Without `sudo` you can read the
  active and selected system paths, unit state, `mailq`, `free`, `df` and the
  Fredy container's cgroup counters under
  `/sys/fs/cgroup/machine.slice/libpod-*.scope`.
- For root-only work (Fredy `podman logs`, `/root/fredy-backups`, any
  activation), give Felix the command to run in a normal terminal and paste
  back. The `!` prefix has no TTY, so `sudo` cannot prompt there. Say which
  machine each command is for.
- The VPS login shell is zsh: pipe multi-line scripts to `sh -s`, and quote
  globs. Background samplers stop when the session ends, so keep them short.
- VPS `ls` and journal output show CET/CEST. `podman logs --since …Z` and
  Fredy's `debug_logs` use UTC.

## Agent skills

### Issue tracker

GitHub issues in `maurerf/nixos`, including wayfinder maps as sub-issue trees
with native blocking. See [issue tracker](docs/agents/issue-tracker.md).

### Domain docs

Single-context; decisions go to `docs/decisions.md`, not `docs/adr/`. See
[domain docs](docs/agents/domain.md).

## Review checklist

`/mattpocock-skills:code-review` judges its Standards axis against these hard
standards (Fowler smells are judgement calls on Nix):

- Every affected host was identified and validated per
  [select checks](docs/deployment.md#select-checks); missing native builds are
  reported, not implied.
- Linux-base changes leave the VPS toplevel `drvPath` unchanged unless a VPS
  change is intended. `configurationRevision` comes from `self.rev`, so compare
  only trees with identical revision metadata, e.g. the candidate and a
  disposable worktree of `main`, both with an uncommitted change.
- No credentials, private keys or secrets; state versions unchanged unless a
  documented migration.
- Services, state, access or deployment changes are checked against
  [deployment](docs/deployment.md), [VPS recovery](docs/vps-recovery.md) and
  [decisions](docs/decisions.md): migrations, recovery route, approval needs.
- Documentation claims match the Nix sources; links and anchors resolve;
  directly affected knowledge is updated.
- No unnecessary complexity or scope beyond the issue.

Do not add pre-push hooks, API credentials, GitHub AI review or required AI
status checks. Preserve the deterministic [Nix CI](.github/workflows/checkup.yml).

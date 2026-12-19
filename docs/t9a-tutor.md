# T9A tutor web app on the VPS

[Knowledge index](README.md) · [Deployment](deployment.md) · [VPS recovery](vps-recovery.md)

Self-hosted web app from the private repo `maurerf/learn-t9a`: one Node process on
`127.0.0.1:5179` behind nginx at `https://t9a.maurerf.com`, SQLite state, its own
password login. [`modules/t9a-tutor.nix`](../modules/t9a-tutor.nix) declares the
service (paths, port and host name fixed there); [`machines/vps.nix`](../machines/vps.nix) enables it with the package from
the `learn-t9a` flake input. Activation needs the [deployment approval](deployment.md#deployment).

The tutor uses the Claude API (`T9A_TUTOR_BACKEND=api`, billed per token from prepaid
API credits, spend limit set in the Claude Console). Buy those credits in the Console
(Settings → Billing), for the organization that owns the key: usage credits on a claude.ai
plan do not pay for the API, and the app then shows "Your credit balance is too low".
The Agent SDK backend (about 395 MiB per call and a logged-in Claude Code) does not fit
this VPS. Live on the VPS, the service peaked at 112 MiB across a real tutor call
(2026-11-19; 156 MiB during the first start with page rendering); `MemoryMax` is 256M.

## Source of the package

`learn-t9a` is private. The flake input is `git+https`, locked on a machine whose git
reads the repo with the operator's normal GitHub login. The VPS holds no GitHub
credential: before each VPS rebuild, copy the locked flake and all its inputs into the
VPS store from a machine with both the GitHub login and VPS SSH access (the Mac, or
desktop-pc with its VPS key; `maurerf.com` and `mail.maurerf.com` share one host key):

```sh
nix flake archive --to ssh://maurerf.com "github:maurerf/nixos/$CANDIDATE"
# desktop-pc:
nix flake archive --to 'ssh://fdm@mail.maurerf.com?ssh-key=/home/fdm/.ssh/id_ed25519_vps' "github:maurerf/nixos/$CANDIDATE"
```

`nixos-rebuild` on the VPS then finds the locked `learn-t9a` source in its store and
does not fetch it. The source tree includes the copyrighted rules files, so they
are in the VPS store too; accepted in [decisions](decisions.md) (single-user VPS).
The copy is accepted for the non-trusted SSH user `fdm` (source paths are
content-addressed), and the VPS then evaluates the candidate without reaching the repo
(both checked for `564838c` on 2026-11-19). If that ever fails, stop and decide; do not
add `fdm` to `trusted-users` or put a token on the VPS without a recorded decision.

CI cannot fetch the repo either: it overrides the input with the stub in
[`ci/learn-t9a-stub`](../ci/learn-t9a-stub/flake.nix), so a green CI run says nothing
about the app itself. Before activation, build the candidate's `vps` system locally
with the real input.

## One-time setup

1. DNS: `A`/`AAAA` record `t9a.maurerf.com` to the VPS (as for Fredy). Ports 80 and
   443 are already open for Fredy; recheck the Vultr firewall.
2. API key (before activation): create it in the Claude Console ("Somewhere else",
   name `t9a-vps`). Copy the `sk-ant-api03-…` secret from the creation dialog, not the
   `apikey_…` ID from the key list. Write it privately, without echo or shell history, as a root-only
   file; systemd passes it to the service as the credential `anthropic-api-key`
   (`LoadCredential`), so it never enters the nix store or a unit file:
   ```sh
   sudo sh -c 'umask 077; set -C; printf "API key: " >&2; read -rs k && printf %s "$k" > /etc/checkup-secrets/t9a-anthropic-api-key; echo >&2'
   sudo stat -c '%U:%G %a %s %n' /etc/checkup-secrets/t9a-anthropic-api-key   # root:root 600, about 108 bytes
   ```
3. Content: activation creates the `t9a-tutor` group and `/srv/t9a-tutor/content`
   (`root:t9a-tutor 0750`) but does not start the service until
   `rules/text` exists there (`ConditionPathExists`), so the first start never seeds
   against empty content. Copy the learn-t9a `content/` directory (rules PDFs and
   texts, the army list and the flashcard deck). From a learn-t9a checkout on the Mac:
   ```sh
   rsync -a --delete content/ maurerf.com:/tmp/t9a-content/
   ssh maurerf.com 'sudo rsync -a --delete --chown=root:t9a-tutor --chmod=D750,F640 /tmp/t9a-content/ /srv/t9a-tutor/content/ && rm -rf /tmp/t9a-content'
   ```
4. Progress data (optional, once, before the first start): stop the app on the
   desktop and run `sqlite3 app/.state/t9a.sqlite 'PRAGMA wal_checkpoint(TRUNCATE)'`.
   On the VPS create the state dir (`sudo install -d -o t9a-tutor -g t9a-tutor -m 0700
   /var/lib/t9a-tutor`) and put that file there as `t9a.sqlite`, owner `t9a-tutor`,
   mode 0600, with no `t9a.sqlite-wal`/`-shm` beside it. Without it the app seeds
   itself on first start (imported records and flashcard state, no later progress).
   Then `sudo systemctl start t9a-tutor`.
5. Page images, as the service user, from a directory it can read (`find` fails in
   `/home/fdm`):
   `cd / && sudo -u t9a-tutor env T9A_CONTENT_DIR=/srv/t9a-tutor/content T9A_STATE_DIR=/var/lib/t9a-tutor t9a-render-pages`
6. Password: the first visitor sets it. Set it promptly through an SSH tunnel
   (`ssh -L 5179:127.0.0.1:5179 maurerf.com`, then `http://127.0.0.1:5179`), ideally
   before DNS points at the VPS. Everything except the login is behind it.

## Updating the app

Bump the input with `nix flake update learn-t9a`, then copy the candidate to the VPS
store as in [Source of the package](#source-of-the-package). The app's `content/` is
not part of the package: if `git diff --stat <old> <new> -- content` in learn-t9a
shows changes, copy it again with [step 3 of the setup](#one-time-setup) right after
the activation. Do not copy it before: the running app may still need files that the
copy deletes (the app at `1b894bf` loads its drill generators from `content/`, and apps before
learn-t9a#113 read the flashcard deck from `content/legacy/`). A
rollback to an older generation needs that generation's `content/` copied again.
For a new rules version, use the [order below](#new-rules-version-or-seed) instead.

The schema migrates itself on start (`PRAGMA user_version`), and an older generation
cannot read a migrated database. If the schema changed, take a consistent copy
before the activation (the database is in WAL mode, so use `sqlite3 … ".backup …"`
as in [Job and setting edits](vps-recovery.md#job-and-setting-edits)). A rollback
then needs that copy restored. The daily `backups/` are the fallback.

### New rules version or seed

Since learn-t9a `ba53001`, the app checks two values on each start
(`app/server/src/db/rules-change.ts`): the rules version, from the RB text file
name in `content/rules/text`, and a hash of the seed in the package. The database
keeps both in its `meta` table. If one of them changed, the app writes the seed
into the seeded questions, teach-backs and topics, drops seeded items that the
seed no longer has, and flags items to review. A new rules version also resets
the Leitner box of changed cards and drops the state of removed cards. A code
rollback does not undo these changes. The app logs one `rules … ->` line when
it makes them.

A seed change with the same rules version needs only a database copy before the
activation. For a new rules version, do these steps on the VPS:

1. Stop the service: `sudo systemctl stop t9a-tutor`.
2. Take the database copy (`.backup`, as above) to `/root/t9a-backups/`.
3. Copy the old content for the rollback, with the `TS` of step 2:
   `sudo cp -a /srv/t9a-tutor/content "/root/t9a-backups/content-$TS"`.
4. Copy the new `content/` with [step 3 of the setup](#one-time-setup).
5. Activate. The activation starts the stopped unit (seen on 2026-12-19); if it does
   not, run `sudo systemctl start t9a-tutor`. The new app starts once, on the new
   content. It resets only cards that have stored state.
6. Render the page images again with `-f`: [step 5 of the setup](#one-time-setup)
   skips a book when its image count equals its PDF page count.

To roll back: stop the service, activate the old generation, restore the database
copy and the old content, then start the service.

## Checks after activation

`curl -s https://t9a.maurerf.com/api/health` gives `{"ok":true}`;
`curl -s -o /dev/null -w '%{http_code}' https://t9a.maurerf.com/api/topics` gives 401; one rules question in the app returns verified quotes;
`/var/lib/t9a-tutor/tutor-usage.jsonl` gains a line per tutor call; `systemctl status
t9a-tutor` shows the memory peak.

## Backups and state

State is `/var/lib/t9a-tutor` (mode 0700): `t9a.sqlite`, daily backups in `backups/`,
page images in `pages/` (rebuildable), `tutor-usage.jsonl`. Copy the backups off the
VPS; the disk had 29 GiB free on 2026-11-19. Revoke the API key in the Console if the VPS or the
key file may be exposed.

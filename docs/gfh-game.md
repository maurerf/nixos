# gfh-game on the VPS

[Knowledge index](README.md) · [Deployment](deployment.md) · [VPS recovery](vps-recovery.md)

Browser game from the private repo `maurerf/gfh-game`, at `https://gfh.maurerf.com`.
nginx serves the built files from the nix store. There is no process, no state and no
backup. One shared password (HTTP basic auth) protects every page.
[`modules/gfh-game.nix`](../modules/gfh-game.nix) declares the host and
[`machines/vps.nix`](../machines/vps.nix) enables it. Activation needs the
[deployment approval](deployment.md#deployment).

This repo is public: do not name the place that the game shows, and do not put the
password or its hash here.

## Source of the package

The input `gfh-game` is private and works like `learn-t9a`: lock it with the operator's
GitHub login and copy the candidate's inputs to the VPS store before each rebuild
([procedure](t9a-tutor.md#source-of-the-package)). CI uses the stub in
[`ci/gfh-game-stub`](../ci/gfh-game-stub/flake.nix), so build the `vps` system locally
with the real input before activation.

## Password

nginx reads `/etc/nginx-passwords/gfh-game` (`root:nginx`, `0640`) on each request.
Without the file nobody gets in: nginx answers 401, and 403 after a login attempt. The
other hosts work as usual.
`/etc/checkup-secrets` does not work for it, because only root can enter that directory.
The user name is `gast`. Create the file once on the VPS:

```sh
sudo install -d -o root -g nginx -m 0750 /etc/nginx-passwords
sudo install -o root -g nginx -m 0640 /dev/null /etc/nginx-passwords/gfh-game
```

Then set the password. Run the same line to change it; a change needs no reload.
`mkpasswd` asks once, without a second entry:

```sh
printf 'gast:%s\n' "$(mkpasswd -m bcrypt)" | sudo tee /etc/nginx-passwords/gfh-game >/dev/null
```

## Updating the game

`nix flake update gfh-game`, then deploy as usual.

## Checks after activation

DNS for `gfh.maurerf.com` must point to the VPS before activation, because ACME needs it
for the certificate (a wildcard record did on 2026-12-23).

`curl -s -o /dev/null -w '%{http_code}\n' https://gfh.maurerf.com/` gives 401. With
`-u gast` it asks for the password and gives 200. Only the 200 proves that the password
file works. The other hosts still answer.

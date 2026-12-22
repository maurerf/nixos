# CI stand-in for the private gfh-game flake input, which GitHub Actions cannot fetch.
# CI passes `--override-input gfh-game path:./ci/gfh-game-stub`; nixpkgs follows this
# repo's lock. The real site is built locally before activation (docs/gfh-game.md).
{
  description = "CI stub for gfh-game";

  outputs = { nixpkgs, ... }: {
    packages.x86_64-linux.site =
      nixpkgs.legacyPackages.x86_64-linux.writeTextDir "index.html" "gfh-game CI stub, not the real site";
  };
}

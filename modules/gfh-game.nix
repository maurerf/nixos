{ config, lib, ... }:

let
  cfg = config.services.gfh-game;
  domain = "gfh.maurerf.com";
  # Placed by hand, root:nginx 0640 (docs/gfh-game.md). Without it nobody gets in here, and the other hosts work.
  passwordFile = "/etc/nginx-passwords/gfh-game";
in
{
  options.services.gfh-game = {
    enable = lib.mkEnableOption "the gfh-game static site behind a shared password";

    package = lib.mkOption {
      type = lib.types.package;
      description = "The built site (packages.x86_64-linux.site of the gfh-game flake).";
    };
  };

  config = lib.mkIf cfg.enable {
    services.nginx.virtualHosts.${domain} = {
      enableACME = true;
      forceSSL = true;
      basicAuthFile = passwordFile;
      root = cfg.package;
    };
  };
}

{ flakeSelf, config, ... }:
let
  # Redis used by the Ray engine for task state, results and progress updates
  redisPort = 6380;
in
{
  imports = [
      flakeSelf.nixosProfiles.docling-serve
  ];

  services.docling-serve = {

    enable = true;
    # behind nginx
    host = "127.0.0.1";
    port = 5001; # 5001 par defaut
    openFirewall = false;

    # Ray engine: required by /v1/extract/source/async (local and rq answer 501).
    # "local" starts a Ray instance inside the service (docling-serve maps it to ray.init(address=None));
    # use "ray://host:10001" to connect to an external Ray cluster instead.
    environment = {
      # on
      DOCLING_SERVE_ENG_KIND = "ray";
      DOCLING_SERVE_ENG_RAY_ADDRESS = "local";
      DOCLING_SERVE_ENG_RAY_REDIS_URL = "redis://127.0.0.1:${toString redisPort}/0";
      # Ray writes to ~/.ray; the unit uses DynamicUser (no home, read-only /), so HOME
      # would be "/" and ray.init() fails with "Failed to create //.ray: Read-only file system"
      HOME = config.services.docling-serve.stateDir;
    };
  };

  # we need a redis for it what !
  services.redis.servers.docling-serve = {
    enable = true;
    bind = "127.0.0.1";
    port = redisPort;
  };

  systemd.services.docling-serve = {
    requires = [ "redis-docling-serve.service" ];
    after = [ "redis-docling-serve.service" ];
    # mails tetos.server.notificationEmail, see nixos/modules/tetos.nix
    onFailure = [ "send-mail-to-teto@%n-failure.service" ];
  };
}

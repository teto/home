# Extends the upstream nginx module
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.nginx;

  unknownHostPage = pkgs.writeTextDir "unknown-host.html" ''
    <!DOCTYPE html>
    <html lang="en">
      <head>
        <meta charset="utf-8">
        <title>404 - Unknown host</title>
      </head>
      <body>
        <h1>404 - Unknown host</h1>
        <p>No service is configured under this name on ${config.networking.hostName}.</p>
      </body>
    </html>
  '';
in
{
  options.services.nginx.addCatchAllPage = lib.mkEnableOption ''
    a default virtual host that answers requests for unknown names (and bare IP access)
    with a 404 error page. Without an explicit default, nginx serves the first virtual
    host in alphabetical order. Only covers plain HTTP, not HTTPS
  '';

  config = lib.mkIf (cfg.enable && cfg.addCatchAllPage) {
    services.nginx.virtualHosts."_" = {
      default = true;
      root = unknownHostPage;
      extraConfig = "error_page 404 /unknown-host.html;";
      locations."/".return = "404";
      locations."= /unknown-host.html".extraConfig = "internal;";
    };
  };
}

/*
  smartdns-rs on jedha, side by side with the other resolvers:
  - systemd-resolved stub on 127.0.0.53:53
  - hickory-dns on 192.168.1.83:153

  Listens on localhost only for now; try it with
    dig @127.0.0.1 -p 6053 nixos.org
*/
{ flakeSelf, ... }:
{
  _imports = [
    flakeSelf.nixosModules.smartdns-rs
  ];

  enable = true;

  settings = {
    bind = [
      "127.0.0.1:6053"
      "[::1]:6053"
    ];

    # Encrypted upstreams addressed by IP, so no bootstrap resolution is needed
    server-https = [
      "https://1.1.1.1/dns-query"
      "https://9.9.9.9/dns-query"
    ];
    server-tls = [ "9.9.9.9" ];
    server-quic = [ "94.140.14.140" ];

    # Return the fastest answering IP among upstream results
    speed-check-mode = "ping,tcp:443";

    cache-size = 4096;
    cache-persist = true;
    prefetch-domain = true;
    serve-expired = true;
  };
}

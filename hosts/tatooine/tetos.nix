{
  flakeSelf,
  config,
  lib,
  secretsFolder,
  withSecrets,
  ...
}:
{
  allowUpnp = true;

}
# // lib.optionalAttrs withSecrets {
// lib.mkIf config.tetos.withSecrets {
  wireguard = {
    # wg0 is set up with wg-quick in ./networking/wg-quick.nix instead;
    # the values below are kept since that file (and other hosts) read them
    enable = lib.mkForce false;
    id = 2;
    publicKey = "HPrWcZUuJMsxc+qDrN08IC9GJoy/c1UofmvmTC/bm3U=";
    privateKeyFile = "${secretsFolder}/wireguard/${config.networking.hostName}-wg.key";
  };
}

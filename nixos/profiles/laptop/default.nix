{
  config,
  lib,
  pkgs,
  ...
}:
{
  # use tuned ?
  powerManagement = {
    # this fucking kills the mouse
    powertop.enable = false;
    # cpuFreqGovernor = "powersave";
  };

  environment.systemPackages = [
    # pkgs.power-options # packaged myself

    # batctl needs a systemd service to be persistant
    pkgs.batctl # to control battery thresholds
  ];

  # edns sometimes doesn't work on access points
  networking.resolvconf.dnsExtensionMechanism = false;

  # Recent versions of glibc will issue both ipv4 (A) and ipv6 (AAAA) address queries at the same  time,  from  the  same port.
  # Sometimes upstream routers will systemically drop the ipv4 queries. The symptom of this problem is that ‘getent
  # hosts  example.com’ only returns ipv6 (or perhaps only ipv4) addresses. The workaround for this is to specify the op‐ tion ‘single-request’ in /etc/resolv.conf. This option enables that
  networking.resolvconf.dnsSingleRequest = true; # juste pour test

  services.logind = {
    settings.Login = {
      # conflicted with another value
      #   RuntimeDirectorySize="6G";

      # see https://bbs.archlinux.org/viewtopic.php?id=225977 for problems with LID
      # lidSwitch = "ignore";
      HandleLidSwitchExternalPower = "ignore";
      HandleLidSwitch = "suspend";
    };
  };
}

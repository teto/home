{ withSecrets }:
{

  home.stateVersion = "26.11";

  programs.ssh.enable = withSecrets;

  programs.ssh.enableDefaultConfig = false;

}

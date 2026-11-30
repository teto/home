{

  programs.noctalia = {
    enable = true;
    # it is toml
    settings = builtins.fromJSON (builtins.readFile ./noctalia-settings.toml);
  };
}

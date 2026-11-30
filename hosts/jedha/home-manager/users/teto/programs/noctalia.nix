{

  programs.noctalia = {
    enable = true;
    # it is toml
    settings = fromTOML (builtins.readFile ./noctalia-settings.toml);
  };
}

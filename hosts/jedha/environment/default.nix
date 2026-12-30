{
  dotfilesPath,
  ...
}:
{
  # this triggers an haumea error
  # systemPackages = [ config.services.hickory-dns.package ];
  # set on shell initialisation (e.g. in /etc/profile
  variables = {
  };

  # variables set by PAM early in the process
  #   Also, these variables are merged into environment.variables[
  sessionVariables = {
    # WLR_NO_HARDWARE_CURSORS = "1";
    # TODO move it
    LIBVA_DRIVER_NAME = "nvidia";
    __GLX_VENDOR_LIBRARY_NAME = "nvidia";

    # overriden by HM so we shall be careful ?
    XDG_CONFIG_HOME = "${dotfilesPath}/config";
  };

  # TODO check how it interacts with less
  # etc."inputrc".source = ../../config/inputrc;
}

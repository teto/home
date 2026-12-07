{
  appimageTools,
  fetchurl,
  lib,
}:

let
  pname = "open-webui-tether";
  version = "0.1.16";

  src = fetchurl {
    url = "https://github.com/open-webui/tether/releases/download/v${version}/tether_x86_64.AppImage";
    hash = "sha256-HmbuxEqIcIaipF0pCdxnD9tWw9X311S97fYmMmKxeEw=";
  };

  appimageContents = appimageTools.extract { inherit pname version src; };
in
appimageTools.wrapType2 {
  inherit pname version src;

  extraInstallCommands = ''
    install -Dm444 \
      "${appimageContents}/usr/share/icons/hicolor/1024x1024/apps/tether.png" \
      "$out/share/icons/hicolor/1024x1024/apps/tether.png"
    install -Dm444 \
      "${appimageContents}/tether.desktop" \
      "$out/share/applications/tether.desktop"
    substituteInPlace "$out/share/applications/tether.desktop" \
      --replace-fail "Exec=AppRun --no-sandbox" \
        "Exec=open-webui-tether --no-sandbox"
  '';

  meta = {
    description = "Desktop companion for Open WebUI";
    homepage = "https://docs.openwebui.com/ecosystem/tether/";
    changelog = "https://github.com/open-webui/tether/releases/tag/v${version}";
    license = lib.licenses.unfree;
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    mainProgram = "open-webui-tether";
    platforms = [ "x86_64-linux" ];
    unfreeRedistributable = false;
  };
}

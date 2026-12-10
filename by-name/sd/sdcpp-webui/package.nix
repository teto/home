# Web UI of stable-diffusion.cpp's sd-server.
# The nixpkgs build of stable-diffusion-cpp has no pnpm in the sandbox, so its sd-server
# ships without the embedded frontend: build it here and pass it via --serve-html-path.
{
  lib,
  stdenvNoCC,
  stable-diffusion-cpp,
  fetchPnpmDeps,
  nodejs,
  pnpm_10,
  pnpmConfigHook,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "sdcpp-webui";
  # the frontend is a git submodule pinned by the stable-diffusion.cpp source
  inherit (stable-diffusion-cpp) version;

  src = "${stable-diffusion-cpp.src}/examples/server/frontend";

  strictDeps = true;

  pnpmDeps = fetchPnpmDeps {
    inherit (finalAttrs) pname version src;
    pnpm = pnpm_10;
    fetcherVersion = 3;
    hash = "sha256-ocImnMPFHhnuJj3gUN8WsfSur/peLIKiozpPDHU1tAA=";
  };

  nativeBuildInputs = [
    nodejs
    pnpmConfigHook
    pnpm_10
  ];

  buildPhase = ''
    runHook preBuild
    pnpm run build
    runHook postBuild
  '';

  # vite-plugin-singlefile inlines everything into index.html
  installPhase = ''
    runHook preInstall
    install -Dm644 dist/index.html $out/index.html
    runHook postInstall
  '';

  meta = {
    description = "Web UI for stable-diffusion.cpp's sd-server";
    homepage = "https://github.com/leejet/sdcpp-webui";
    license = lib.licenses.mit;
    platforms = lib.platforms.all;
  };
})

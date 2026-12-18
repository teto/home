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
    inherit (finalAttrs) version src;
    # fetchPnpmDeps names its output "${pname}-pnpm-deps", without the version: since the
    # version follows nixpkgs' stable-diffusion-cpp, a stale hash would silently reuse the
    # old deps (ERR_PNPM_NO_OFFLINE_TARBALL). With the version in the name, a bump forces a
    # refetch, and a stale hash fails with a plain hash mismatch.
    pname = "${finalAttrs.pname}-${finalAttrs.version}";
    pnpm = pnpm_10;
    fetcherVersion = 3;
    # valid from 1141 (unchanged in 1203); 1104 was sha256-ocImnMPFHhnuJj3gUN8WsfSur/peLIKiozpPDHU1tAA=
    hash = "sha256-g+KYypXv8sg3PXI3WI8FhY5bOxd4tb7gD35vWRbmXNc=";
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

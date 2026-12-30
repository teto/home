{
  lib,
  rustPlatform,
  fetchFromGitHub,
  installShellFiles,
  versionCheckHook,
  nix-update-script,
  libGL,
  libx11,
  libxcb,
  libxcursor,
  libxi,
  libxkbcommon,
  libxrandr,
  vulkan-loader,
  wayland,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "segler";
  version = "0.5.0";

  src = fetchFromGitHub {
    owner = "excelano";
    repo = "segler";
    tag = "v${finalAttrs.version}";
    hash = "sha256-Sp+dDBbUWGjDw/gQLhAWoYZVw1l560jnpLmokkVHXs8=";
  };

  cargoHash = "sha256-cbMtOoBRxM8vl++L1EiOi4WOMHv1RnpavR/V2G9FsME=";

  nativeBuildInputs = [ installShellFiles ];

  postInstall = ''
    # desktop entry, media types and icons
    sh packaging/linux/install.sh --prefix $out --no-binary

    for page in segler segler-desktop; do
      substitute packaging/debian/$page.1.in $page.1 \
        --replace-fail @VERSION@ ${finalAttrs.version}
      installManPage $page.1
    done
  '';

  # winit / wgpu / glutin dlopen these at runtime
  postFixup = ''
    patchelf --add-rpath ${
      lib.makeLibraryPath [
        libGL
        libx11
        libxcb
        libxcursor
        libxi
        libxkbcommon
        libxrandr
        vulkan-loader
        wayland
      ]
    } $out/bin/segler-desktop
  '';

  nativeInstallCheckInputs = [ versionCheckHook ];
  # the desktop binary would try to open a window
  versionCheckProgram = "${placeholder "out"}/bin/segler";
  doInstallCheck = true;

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Editor and command-line tool for DocLang documents";
    homepage = "https://github.com/excelano/segler";
    changelog = "https://github.com/excelano/segler/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.asl20;
    maintainers = with lib.maintainers; [ teto ];
    mainProgram = "segler-desktop";
    platforms = lib.platforms.linux;
  };
})

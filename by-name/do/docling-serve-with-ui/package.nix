{
  python3Packages,
  docling-serve-ui,
}:
let
  # the Python module (dependencies still propagated), with the web UI bundled
  module = python3Packages.docling-serve.overridePythonAttrs (old: {
    postInstall = (old.postInstall or "") + ''
      # glob the existing package dir (stdenv uses nullglob, so a glob on the
      # not-yet-existing ui_static would expand to nothing)
      for d in $out/lib/python3*/site-packages/docling_serve; do
        cp -r ${docling-serve-ui} "$d/ui_static"
      done
    '';
  });
in
(python3Packages.toPythonApplication module).overrideAttrs (old: {
  passthru = (old.passthru or { }) // {
    # toPythonApplication stops propagating the dependencies, so use this one with
    # python3.withPackages (see nixos/profiles/docling-serve.nix)
    inherit module;
  };
})

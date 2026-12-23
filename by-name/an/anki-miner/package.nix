{
  lib,
  fetchFromGitHub,
  ffmpeg,
  ffsubsync,
  python3Packages,
}:

let
  # Japanese phrase segmentation for line wrapping; imported lazily by
  # anki_miner.gui.utils.phrase_wrap. Not in nixpkgs.
  budoux = python3Packages.buildPythonPackage rec {
    pname = "budoux";
    version = "0.11.0";
    pyproject = true;

    src = python3Packages.fetchPypi {
      inherit pname version;
      hash = "sha256-K64/cwGGDuZEcfZQXi+IJnNDpZkImwdA6VgS66dsRZo=";
    };

    build-system = [ python3Packages.setuptools ];

    pythonImportsCheck = [ "budoux" ];

    meta = {
      description = "Standalone, small, language-neutral line break organizer";
      homepage = "https://github.com/google/budoux";
      license = lib.licenses.asl20;
    };
  };
in
python3Packages.buildPythonApplication {
  pname = "anki-miner";
  version = "3.14.0-unstable-2026-12-18";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "0xzerolight";
    repo = "anki_miner";
    rev = "300fde145833bf0a34e1b72c16b9de5ca8016a6d";
    hash = "sha256-fozvVMonDCUIgdlO0xry6ImzX10M4QwDtypj9OXF2zc=";
  };

  build-system = with python3Packages; [
    setuptools
    wheel
  ];

  dependencies =
    (with python3Packages; [
      charset-normalizer
      fugashi
      gtts
      lxml
      # python-mpv; nixpkgs patches it to load libmpv from the store
      mpv
      mutagen
      packaging
      pillow
      psutil
      pypdf
      pyqt6
      pysubs2
      rapidfuzz
      requests
      truststore
      unidic-lite
      websockets
      yt-dlp
    ])
    ++ [
      budoux
      # only packaged as an application in nixpkgs, built with the same python
      (python3Packages.toPythonModule ffsubsync)
    ];

  pythonRelaxDeps = [ "requests" ];

  makeWrapperArgs = [
    "--prefix"
    "PATH"
    ":"
    (lib.makeBinPath [ ffmpeg ])
  ];

  pythonImportsCheck = [ "anki_miner" ];

  # Upstream tests include GUI, network, YouTube, and AnkiConnect integration
  # coverage that is not suitable for a sandboxed package build.
  doCheck = false;

  meta = {
    description = "Automated vocabulary mining from media with Anki integration";
    homepage = "https://github.com/0xzerolight/anki_miner";
    license = lib.licenses.gpl3Plus;
    maintainers = with lib.maintainers; [ teto ];
    mainProgram = "anki_miner_gui";
  };
}

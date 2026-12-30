{
  lib,
  fetchFromGitHub,
  buildNpmPackage,
  stdenvNoCC,
  makeWrapper,
  python3,
  tesseract,
  poppler-utils,
}:
let
  version = "0.2.0-unstable-2026-12-04";

  # after 0.2.0: runs the in-memory engine in a single worker, OCR fallback fixes
  src = fetchFromGitHub {
    owner = "duckling-ui";
    repo = "duckling";
    rev = "41314b925575ea86cf5aa4bbf82c16124e3ce707";
    hash = "sha256-x7IlwudZhBpgp+cAC0VxjmCHBr5+WsUbXp2gvOzmuYg=";
  };

  # static files, to be served next to the backend's /api
  frontend = buildNpmPackage {
    pname = "duckling-frontend";
    inherit version src;
    sourceRoot = "${src.name}/frontend";
    # upstream's lockfile lacks the URL of many packages: same versions, completed
    # from the npm registry
    postPatch = ''
      cp ${./package-lock.json} package-lock.json
    '';
    npmDepsHash = "sha256-vKAO6bWcq5sU3hmjDiIYPkH0cgHIhdHCVk460qKQ2us=";
    installPhase = ''
      runHook preInstall
      cp -r dist $out
      runHook postInstall
    '';
  };

  # without mkdocs (only builds the in-app documentation)
  # nor pymupdf (optional PDF renderer, mupdf 1.28.5 fails to build)
  pythonEnv = python3.buildEnv.override {
    # docling and docling-slim both install bin/docling
    ignoreCollisions = true;
    extraLibs = with python3.pkgs; [
      docling
      docling-core
      flask
      flask-cors
      flask-limiter
      gunicorn
      psutil
      python-dotenv
      pyyaml
      redis
      rq
      sqlalchemy
      werkzeug
      markdown
    ];
  };
in
stdenvNoCC.mkDerivation {
  pname = "duckling";
  inherit version src;

  nativeBuildInputs = [ makeWrapper ];

  # uploads, results, history and secret key are stored next to the code by default
  postPatch = ''
    substituteInPlace backend/config.py \
      --replace-fail 'BASE_DIR = BACKEND_DIR.parent.absolute()' 'BASE_DIR = Path(os.environ["DUCKLING_STATE_DIR"])' \
      --replace-fail 'DATA_FOLDER = BACKEND_DIR' 'DATA_FOLDER = BASE_DIR / "data"'
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p $out/share/duckling
    cp -r backend $out/share/duckling/
    rm -r $out/share/duckling/backend/tests

    makeWrapper ${pythonEnv}/bin/gunicorn $out/bin/duckling \
      --prefix PATH : ${
        lib.makeBinPath [
          tesseract
          poppler-utils
        ]
      } \
      --add-flags "--chdir $out/share/duckling/backend duckling:app"

    runHook postInstall
  '';

  passthru = { inherit frontend; };

  meta = {
    description = "Web UI for docling";
    homepage = "https://github.com/duckling-ui/duckling";
    license = lib.licenses.mit;
    mainProgram = "duckling";
    platforms = lib.platforms.linux;
  };
}

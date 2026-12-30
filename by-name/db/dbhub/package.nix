{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  pnpm_10,
  fetchPnpmDeps,
  pnpmConfigHook,
  nodejs_22,
  makeBinaryWrapper,
  nix-update-script,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "dbhub";
  version = "2.1.0";

  src = fetchFromGitHub {
    owner = "bytebase";
    repo = "dbhub";
    tag = "v${finalAttrs.version}";
    hash = "sha256-bePo55sW0RVmsD6laIOX4XWjWy/7kaKsEiPGCD9QDVw=";
  };

  # The workbench web UI (served with --transport=http) lives in the
  # "frontend" workspace, so dependencies of both workspaces are needed.
  pnpmWorkspaces = [
    "dbhub"
    "@dbhub/frontend"
  ];

  pnpmDeps = fetchPnpmDeps {
    inherit (finalAttrs)
      pname
      version
      src
      pnpmWorkspaces
      ;
    pnpm = pnpm_10;
    fetcherVersion = 4;
    hash = "sha256-HkG5eU8cy2DgV/xBoKEephkmPrb7w7R27KaQSZrFwvY=";
  };

  nativeBuildInputs = [
    nodejs_22
    pnpmConfigHook
    pnpm_10
    makeBinaryWrapper
  ];

  buildPhase = ''
    runHook preBuild

    # generates API types, bundles the backend with tsup into dist/ and
    # builds the frontend into dist/public
    pnpm run build

    runHook postBuild
  '';

  preInstall = ''
    # `pnpm prune` doesn't support workspaces: reinstall runtime
    # dependencies of the server only.
    rm -rf node_modules frontend/node_modules
    pnpm install \
      --offline \
      --ignore-scripts \
      --filter=dbhub \
      --frozen-lockfile \
      --prod
    # https://github.com/pnpm/pnpm/issues/3645
    find node_modules -xtype l -delete
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p $out/{bin,lib/dbhub}
    cp -r dist node_modules package.json $out/lib/dbhub/

    makeWrapper ${lib.getExe nodejs_22} $out/bin/dbhub \
      --add-flags $out/lib/dbhub/dist/index.js

    runHook postInstall
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Token-efficient database MCP server for PostgreSQL, MySQL, MariaDB, SQL Server, Oracle, ClickHouse and SQLite";
    homepage = "https://github.com/bytebase/dbhub";
    changelog = "https://github.com/bytebase/dbhub/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ teto ];
    mainProgram = "dbhub";
    platforms = lib.platforms.all;
  };
})

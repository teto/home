{
  lib,
  buildNpmPackage,
  fetchurl,
  nodejs_24,
}:

# Built from the published npm tarball: the git repo is not an npm workspace,
# every client under clients/* has its own lockfile and they are installed by a
# postinstall script, whereas the tarball ships the prebuilt clients.
# package-lock.json is generated with:
#   npm install --package-lock-only --ignore-scripts
buildNpmPackage (finalAttrs: {
  pname = "modelcontextprotocol-inspector";
  version = "2.19.0";

  src = fetchurl {
    url = "https://registry.npmjs.org/@modelcontextprotocol/inspector/-/inspector-${finalAttrs.version}.tgz";
    hash = "sha256-PFUSvLzlHePAx6FYUZ0jYahreib/WKezEdhjL/JGyIw=";
  };

  nodejs = nodejs_24;

  postPatch = ''
    cp ${./package-lock.json} package-lock.json
  '';

  npmDepsHash = "sha256-y/01TIujCdtVSjBv2d4vC1TGoOtEAZIBcsgGBxatoYo=";

  dontNpmBuild = true;
  # skips the postinstall script (scripts/install-clients.mjs) and native builds
  npmFlags = [ "--ignore-scripts" ];

  meta = {
    description = "Visual and CLI testing tool for MCP servers";
    homepage = "https://github.com/modelcontextprotocol/inspector";
    license = with lib.licenses; [
      asl20
      mit
    ];
    mainProgram = "mcp-inspector";
    platforms = lib.platforms.unix;
  };
})

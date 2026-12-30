{
  lib,
  buildGoModule,
  fetchFromGitHub,
}:

buildGoModule (finalAttrs: {
  pname = "mtop";
  version = "1.8.0";

  src = fetchFromGitHub {
    owner = "eladser";
    repo = "mtop";
    tag = "v${finalAttrs.version}";
    hash = "sha256-lysqL9RS8kQqg0fpjDa9r/mGyUFEw5OUcEYCD3EEH5E=";
  };

  vendorHash = "sha256-8Ry/RHUJwsUQdSinSp0toR3AAosiMyG3P6eOZbaKGrI=";

  env.CGO_ENABLED = 0;

  ldflags = [
    "-s"
    "-w"
    "-X main.version=${finalAttrs.version}"
  ];

  meta = {
    description = "htop-like TUI for local LLM servers (Ollama, llama.cpp, LM Studio, vLLM, ...)";
    homepage = "https://github.com/eladser/mtop";
    changelog = "https://github.com/eladser/mtop/blob/v${finalAttrs.version}/CHANGELOG.md";
    license = lib.licenses.mit;
    mainProgram = "mtop";
  };
})

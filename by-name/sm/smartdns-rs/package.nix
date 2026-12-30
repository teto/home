{
  lib,
  rustPlatform,
  fetchFromGitHub,
  versionCheckHook,
  nix-update-script,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "smartdns-rs";
  version = "0.13.1";

  src = fetchFromGitHub {
    owner = "mokeyish";
    repo = "smartdns-rs";
    tag = "v${finalAttrs.version}";
    hash = "sha256-K1DWMA5WjRfdwPj3nBTTKFcSiwdZCC161nbJLGWerBc=";
  };

  cargoHash = "sha256-+Cn7CMQXo4bX9zf+VJ6wfKoVA5MKARcgcdF0gwQB0IU=";

  postPatch = ''
    # Embed a reproducible build date instead of the current time
    substituteInPlace build.rs \
      --replace-fail \
        'let build_timestamp = chrono::Utc::now().timestamp_millis();' \
        'let build_timestamp: i64 = env::var("SOURCE_DATE_EPOCH").map(|s| s.parse::<i64>().unwrap() * 1000).unwrap_or_else(|_| chrono::Utc::now().timestamp_millis());'
  '';

  # nftset.c bindings are generated with bindgen on Linux
  nativeBuildInputs = [ rustPlatform.bindgenHook ];

  # Drop the default "self-update" feature: the binary cannot replace itself in the Nix store
  buildNoDefaultFeatures = true;
  buildFeatures = [ "common" ];

  # Many tests need network access (upstream resolvers, ICMP ping)
  doCheck = false;

  postInstall = ''
    install -Dm644 etc/smartdns/smartdns.conf -t $out/share/smartdns-rs/
  '';

  nativeInstallCheckInputs = [ versionCheckHook ];
  doInstallCheck = true;

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Cross-platform local DNS server written in Rust that selects the fastest IP, with DoT, DoQ, DoH and DoH3 support";
    homepage = "https://github.com/mokeyish/smartdns-rs";
    changelog = "https://github.com/mokeyish/smartdns-rs/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.gpl3Only;
    maintainers = with lib.maintainers; [ teto ];
    mainProgram = "smartdns";
    platforms = lib.platforms.unix;
  };
})

{
  lib,
  fetchgit,
  git,
  nodejs,
  python3,
  rustPlatform,
}:

rustPlatform.buildRustPackage {
  pname = "rustbot-cli";
  version = "2.1.3";

  src = fetchgit {
    url = "https://gitcode.com/xuanwu/rustbot-cli.git";
    rev = "v2.1.3";
    hash = "sha256-RTARBYE+OXgyPtYM9sRTGKddb0rHUQE/wpm0WCPelbU=";
  };

  cargoHash = "sha256-mtDiZmlPrixpmzEUSFufbVMMSG9F7ndIpgNBjSNN99E=";

  # Integration tests run the bundled install.py (python3), build local git
  # fixture repositories (git), and verify MCP runtime dependencies by
  # running the tsx fixture through node (nodejs).
  nativeCheckInputs = [
    git
    nodejs
    python3
  ];

  # Tests mutate process-wide RUSTBOT_HOME/RUSTBOT_SKILL_ROOT and rely on the
  # repo's .cargo/config.toml RUST_TEST_THREADS=1, which the Nix check hook
  # would override with NIX_BUILD_CORES. The CLI also probes a writable HOME
  # before validating arguments, so tests need one in the sandbox.
  dontUseCargoParallelTests = true;
  preCheck = ''
    export HOME=$(mktemp -d)
  '';

  meta = {
    description = "Installer and version manager for RustBot Skills for OpenCode";
    homepage = "https://gitcode.com/xuanwu/rustbot-cli";
    license = lib.licenses.asl20;
    mainProgram = "rust-bot";
    platforms = lib.platforms.all;
  };
}

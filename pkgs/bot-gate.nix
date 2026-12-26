{
  lib,
  aws-lc,
  clippy,
  fetchgit,
  git,
  perl,
  pkg-config,
  python3,
  rustPlatform,
  rustfmt,
}:

rustPlatform.buildRustPackage {
  pname = "bot-gate";
  version = "1.4.3";

  src = fetchgit {
    url = "https://gitcode.com/xuanwu/bot-gate.git";
    rev = "v1.4.3";
    hash = "sha256-Mt0b0dDVha+RQwUj3wGYpoD1ftEY+GnW5JHmx9OdeWM=";
  };

  cargoHash = "sha256-OLkCrH5sV5WNUtXzDj7CUV6shfcw5Mzk0GurhvoNxAg=";

  # rustls (pulled in for HTTPS URLs) defaults to the aws-lc-rs crypto
  # provider, and nixpkgs' cargoUseSystemLibs sets AWS_LC_SYS_USE_SYSTEM=1,
  # so the system library must be discoverable through pkg-config.
  nativeBuildInputs = [ pkg-config ];
  buildInputs = [ aws-lc ];

  # The nix build sandbox can run cargo test with stderr attached to a
  # pseudo-terminal (TERM set), which makes the TUI renderer's color
  # detection enable ANSI output and breaks the ui::terminal plain-text
  # golden tests. Force colors off for the check phase.
  #
  # The builder PTY may also carry a zeroed winsize; crossterm then reports
  # terminal width 0 (clamped to 20) and the UI golden tests render the
  # compact layout instead of the expected one. Force a sane winsize on
  # both descriptors; the redirects fail harmlessly on plain pipes.
  preCheck = ''
    export NO_COLOR=1
    stty rows 24 cols 100 <&1 > /dev/null 2>&1 || true
    stty rows 24 cols 100 <&2 > /dev/null 2>&1 || true
  '';

  # The clippy fixture locks libc 0.2.189, which is not part of the vendored
  # dependency set (0.2.186); align version and checksum so the fixture
  # builds offline.
  postPatch = ''
    substituteInPlace tests/fixtures/botgate-minimal-clippy/Cargo.lock \
      --replace-fail '3eaf3ede3fee6db1a4c2ee091bf8a8b4dccdc6d17f656fb07896ee72867612f2' '68ab91017fe16c622486840e4c83c9a37afeff978bd239b5293d61ece587de66' \
      --replace-fail 'version = "0.2.189"' 'version = "0.2.186"'
  '';

  # Integration tests run real cargo clippy, cargo fmt, git, and python
  # fixtures; the release workflow tests execute scripts/validate-*.sh,
  # which use perl.
  nativeCheckInputs = [
    clippy
    git
    perl
    python3
    rustfmt
  ];

  # Our clippy additionally emits clippy::needless_bool at error level for the
  # minimal clippy fixture's if-guard, which the fixture's expected
  # warning-level lint matrix does not include (upstream developed against
  # an older clippy).
  checkFlags = [
    "--skip gate::checked_in_fast_minimal_clippy_fixture_blocks_managed_rules"
  ];

  meta = {
    description = "CI/CD quality gate tool for Rust projects and workspaces";
    homepage = "https://gitcode.com/xuanwu/bot-gate";
    license = lib.licenses.asl20;
    mainProgram = "bot-gate";
    platforms = lib.platforms.all;
  };
}

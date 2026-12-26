{
  lib,
  fetchgit,
  rustPlatform,
}:

rustPlatform.buildRustPackage {
  pname = "bot-metric";
  version = "1.5.0";

  src = fetchgit {
    url = "https://gitcode.com/xuanwu/bot-metric.git";
    rev = "v1.5.0";
    hash = "sha256-VjuvyA36xSznoHXSCZWDZrId7D/kvbMDyCaTS28aBV0=";
  };

  cargoHash = "sha256-IrhW/fHK70aFtj2qFHttXMATVRS45K6+KRypztODw10=";

  # rustc 1.100 rejects JSON target specs that encode target-pointer-width
  # as a string ("64"); it must be a number. The platform_cfg fixture's spec
  # predates that requirement (upstream developed against an older rustc).
  postPatch = ''
    substituteInPlace test/platform_cfg/main.rs \
      --replace-fail '"target-pointer-width": "64"' '"target-pointer-width": 64'
  '';

  # The nixpkgs cargo setup hook writes the vendoring and target config to
  # $TMPDIR/.cargo/config.toml (its cwd when postUnpack hooks run). The
  # platform_cfg fixtures are created under $TMPDIR and inherit that file as
  # an ancestor cargo config, so its [target."<host>"] rustflags entry
  # suppresses the [build] rustflags each fixture sets (cargo ignores
  # build.rustflags when target-specific rustflags apply), breaking the cfg
  # tests. Strip the target section, appended last by the hook; vendoring
  # stays intact, and the main build gets its linker from the check hook's
  # environment anyway.
  preCheck = ''
    if [ -f "$TMPDIR/.cargo/config.toml" ]; then
      sed -i '/^[[:space:]]*\[target\./,$d' "$TMPDIR/.cargo/config.toml"
    fi
    # The platform_cfg machinery resolves fixture custom JSON target specs by
    # querying rustc directly; stable rustc only accepts those with
    # -Zunstable-options. Appending the flag globally is not an option:
    # `rustc --print cfg -Zunstable-options` additionally reports unstable
    # bare cfg facts (e.g. target_has_atomic), which flips the platform
    # option tests' cfg(test)-only classification of their unsafe fixtures.
    # Interpose a shim that appends the flag (and RUSTC_BOOTSTRAP, which by
    # itself already changes --print cfg output the same way) only to
    # invocations that reference a *.json target spec.
    shim_dir="$TMPDIR/rustc-zunstable-json-only"
    mkdir -p "$shim_dir"
    real_rustc="$(command -v rustc)"
    cat > "$shim_dir/rustc" <<SHIM
    #!/bin/sh
    for arg in "\$@"; do
      case "\$arg" in
        *.json) exec env RUSTC_BOOTSTRAP=1 "$real_rustc" "\$@" -Zunstable-options ;;
      esac
    done
    exec "$real_rustc" "\$@"
    SHIM
    chmod +x "$shim_dir/rustc"
    export PATH="$shim_dir:$PATH"
  '';

  # The diagnostic catalog test asserts pointer identity of static
  # descriptors, which is not guaranteed in release builds that use
  # multiple codegen units.
  checkFlags = [ "--skip diagnostic_codes_are_stable_and_unique" ];

  meta = {
    description = "Rust source metrics and quality analysis";
    homepage = "https://gitcode.com/xuanwu/bot-metric";
    license = lib.licenses.asl20;
    mainProgram = "bot-metric";
    platforms = lib.platforms.all;
  };
}

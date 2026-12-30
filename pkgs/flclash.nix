{
  atk,
  autoPatchelfHook,
  binutils,
  cairo,
  fetchurl,
  fontconfig,
  gdk-pixbuf,
  glib,
  gnutar,
  gtk3,
  harfbuzz,
  jre_headless,
  lib,
  libGL,
  libayatana-appindicator,
  libepoxy,
  libsecret,
  libX11,
  libxkbcommon,
  pango,
  patchelf,
  stdenv,
  wayland,
  xz,
}:

stdenv.mkDerivation {
  pname = "flclash";
  version = "0.9.7";

  src = fetchurl {
    url = "https://github.com/chen08209/FlClash/releases/download/v0.9.7/FlClash-0.9.7-linux-amd64.deb";
    hash = "sha256-5Kb0Dnf9TYZTyYZ1AS8ikGAuivc73g9uN1DGLedAqZk=";
  };

  nativeBuildInputs = [
    autoPatchelfHook
    binutils
    gnutar
    patchelf
    xz
  ];

  buildInputs = [
    atk
    cairo
    fontconfig
    gdk-pixbuf
    glib
    gtk3
    harfbuzz
    jre_headless
    libGL
    libX11
    libayatana-appindicator
    libepoxy
    libsecret
    libxkbcommon
    pango
    stdenv.cc.cc.lib
    wayland
  ];

  dontUnpack = true;

  postPatch = ''
    addAutoPatchelfSearchPath "${jre_headless}/lib"
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p "$out"
    ar p "$src" data.tar.xz | tar -xJ -C "$out"

    # The /opt binaries are self-sufficient: the main binary already carries
    # the bundled lib dir as its first RUNPATH entry (the deb's $ORIGIN/lib,
    # kept by autoPatchelf), and postFixup adds the dir to the Flutter
    # engine's RUNPATH for its bare-name FFI dlopen of libnative.so. Plain
    # symlinks therefore work as bin/ entry points - also for the raw path
    # FlClash writes into its autostart entry, where a wrapper script's
    # environment could never follow it.
    mkdir -p "$out/bin"
    ln -s ../opt/FlClash/FlClash "$out/bin/flclash"
    ln -s ../opt/FlClash/FlClashHelperService "$out/bin/flclash-helper"

    mkdir -p "$out/share"
    cp -a "$out/usr/share/." "$out/share/"
    rm -rf "$out/usr"

    desktop="$out/share/applications/com.follow.clash.desktop"
    urlDesktop="$out/share/applications/flclash-url-handler.desktop"
    cp "$desktop" "$urlDesktop"

    substituteInPlace "$desktop" \
      --replace-fail 'Exec=FlClash %U' 'Exec=/run/current-system/sw/bin/systemctl --user start flclash.service'
    sed -i '/^MimeType=/d' "$desktop"

    substituteInPlace "$urlDesktop" \
      --replace-fail 'Exec=FlClash %U' 'Exec=/run/current-system/sw/bin/flclash %U'
    sed -i '/^Type=Application$/a NoDisplay=true' "$urlDesktop"

    mv "$desktop" \
      "$out/share/applications/flclash.desktop"

    runHook postInstall
  '';

  # The stock autoPatchelf postFixup hook is disabled because the Core hash
  # re-bake below must run after every ELF rewrite; strip and patchelf's
  # fixupOutput hooks all run before postFixup, so patching here is last.
  dontAutoPatchelf = true;

  postFixup = ''
    autoPatchelf "$out"

    # Flutter's engine (libflutter_linux_gtk.so) dlopens the bundled
    # libnative.so by bare name via FFI (flutter_rust_bridge), and a bare
    # name is searched against the *calling object's* DT_RUNPATH, which
    # autoPatchelf fills with store deps only. Append the bundled lib dir
    # to the engine's RUNPATH so the raw /opt/FlClash/FlClash binary starts
    # standalone: FlClash's in-app autostart writes that raw path
    # (Platform.resolvedExecutable) into ~/.config/autostart, and bin/ is
    # only a symlink with no environment to carry.
    patchelf --add-rpath "$out/opt/FlClash/lib" "$out/opt/FlClash/lib/libflutter_linux_gtk.so"

    # The Rust helper refuses to /start a Core whose SHA256 does not match the
    # value embedded at upstream build time, but autoPatchelf rewrites
    # FlClashCore's interpreter/RUNPATH and changes its bytes. Re-bake the
    # patched Core's hash into the helper: both are 64-char ASCII hex strings,
    # so this is a same-length in-place byte substitution that leaves the ELF
    # structure untouched.
    core="$out/opt/FlClash/FlClashCore"
    helper="$out/opt/FlClash/FlClashHelperService"
    embedded=9d10f29844c47e3275500195256e649436a878eecd6d094cc4923da4800a9daa
    patched=$(sha256sum "$core" | cut -d' ' -f1)
    offset=$(grep -abo -- "$embedded" "$helper" | head -n1 | cut -d: -f1)
    if [ -z "$offset" ] || [ "$(grep -abo -- "$embedded" "$helper" | wc -l)" -ne 1 ]; then
      echo "flclash: embedded Core SHA256 not found (or ambiguous) in FlClashHelperService; upstream 0.9.7 changed the constant?" >&2
      exit 1
    fi
    printf '%s' "$patched" | dd of="$helper" bs=1 seek="$offset" conv=notrunc status=none
    grep -aq -- "$patched" "$helper" || { echo "flclash: Core hash re-bake failed" >&2; exit 1; }

    # The app reads the packaged Core hash from manifest.json and sends it in
    # the helper ping; the helper rejects the ping when it disagrees with its
    # embedded value, so the manifest needs the same re-bake.
    substituteInPlace "$out/opt/FlClash/manifest.json" \
      --replace-fail "$embedded" "$patched"
  '';

  meta = {
    description = "A multi-platform proxy client based on ClashMeta";
    homepage = "https://github.com/chen08209/FlClash";
    license = lib.licenses.gpl3Only;
    platforms = [ "x86_64-linux" ];
    mainProgram = "flclash";
  };
}

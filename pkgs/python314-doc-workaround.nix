final: prev: {
  # Python 3.14.11 uses a path relative to Doc/, while nixpkgs' Sphinx hook
  # currently runs from the source root. Apply this only to the package's
  # documentation output and avoid inspecting `prev.python3.version` while
  # the package set fixed point is being constructed.
  python3 = prev.python3 // {
    doc = prev.python3.doc.overrideAttrs (_: {
      preBuildSphinx = ''
        [ -e tools ] || ln -s Doc/tools tools
      '';
    });
  };
}

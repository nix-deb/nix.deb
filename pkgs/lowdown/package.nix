{
  lib,
  stdenv,
  bmake,

  # From scope
  distroName,
  csysroot,

  # Injected from nixpkgs
  lowdown,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${lowdown.pname}";
  inherit (lowdown) version src;

  __structuredAttrs = true;

  nativeBuildInputs = [
    csysroot
    bmake
  ];

  # lowdown uses a custom configure script (not autotools)
  # It accepts KEY=value arguments for CC, AR, CFLAGS, PREFIX, etc.
  configurePhase = ''
    runHook preConfigure

    ./configure \
      CC="${csysroot}/bin/clang" \
      AR="${csysroot}/bin/ar" \
      PREFIX="$out"

    runHook postConfigure
  '';

  # The Makefile uses BSD make syntax, so we must use bmake
  buildPhase = ''
    runHook preBuild

    bmake \
      CC="${csysroot}/bin/clang" \
      AR="${csysroot}/bin/ar" \
      liblowdown.a lowdown.pc

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    bmake \
      CC="${csysroot}/bin/clang" \
      AR="${csysroot}/bin/ar" \
      install_static

    runHook postInstall
  '';

  # Remove bin/ directory if created (to avoid sysroot conflicts)
  postInstall = ''
    rm -rf $out/bin
  '';
})

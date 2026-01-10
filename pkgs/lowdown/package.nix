{
  lib,
  stdenv,
  bmake,

  # From scope
  distroName,
  compiler-rt,

  # Injected from nixpkgs
  lowdown,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${lowdown.pname}";
  inherit (lowdown) version src;

  __structuredAttrs = true;

  nativeBuildInputs = [
    compiler-rt.sysroot
    bmake
  ];

  # lowdown uses a custom configure script (not autotools)
  # It accepts KEY=value arguments for CC, AR, CFLAGS, PREFIX, etc.
  configurePhase = ''
    runHook preConfigure

    ./configure \
      CC="${compiler-rt.sysroot}/bin/clang" \
      AR="${compiler-rt.sysroot}/bin/ar" \
      PREFIX="$out"

    runHook postConfigure
  '';

  # The Makefile uses BSD make syntax, so we must use bmake
  buildPhase = ''
    runHook preBuild

    bmake \
      CC="${compiler-rt.sysroot}/bin/clang" \
      AR="${compiler-rt.sysroot}/bin/ar" \
      liblowdown.a lowdown.pc

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    bmake \
      CC="${compiler-rt.sysroot}/bin/clang" \
      AR="${compiler-rt.sysroot}/bin/ar" \
      install_static

    runHook postInstall
  '';

  # Remove bin/ directory if created (to avoid sysroot conflicts)
  postInstall = ''
    rm -rf $out/bin
  '';

  passthru.sysroot = compiler-rt.sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ finalAttrs.finalPackage ];
  });
})

{
  lib,
  stdenv,

  # From scope
  distroName,
  compiler-rt,

  # Injected from nixpkgs
  bzip2,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${bzip2.pname}";
  inherit (bzip2) version src;

  nativeBuildInputs = [ compiler-rt.sysroot ];

  # bzip2 uses a simple Makefile, not cmake
  dontUseCmakeConfigure = true;

  # Only build the static library, not the binaries or tests
  buildPhase = ''
    runHook preBuild
    make \
      CC="${compiler-rt.sysroot}/bin/clang" \
      AR="${compiler-rt.sysroot}/bin/ar" \
      RANLIB="${compiler-rt.sysroot}/bin/ranlib" \
      CFLAGS="-Wall -Winline -O2 -D_FILE_OFFSET_BITS=64" \
      libbz2.a
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p $out/lib $out/include
    cp libbz2.a $out/lib/
    cp bzlib.h $out/include/
    runHook postInstall
  '';

  passthru.sysroot = compiler-rt.sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ finalAttrs.finalPackage ];
  });
})

{
  lib,
  stdenv,

  # From scope
  distroName,
  csysroot,

  # Injected from nixpkgs
  bzip2,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${bzip2.pname}";
  inherit (bzip2) version src;

  __structuredAttrs = true;

  nativeBuildInputs = [ csysroot ];

  dontUseCmakeConfigure = true;

  makeFlagsArray = [
    "CC=${csysroot}/bin/clang"
    "AR=${csysroot}/bin/ar"
    "RANLIB=${csysroot}/bin/ranlib"
    "CFLAGS=-Wall -Winline -O2 -D_FILE_OFFSET_BITS=64"
  ];
  buildFlags = [ "libbz2.a" ];

  installPhase = ''
    runHook preInstall
    mkdir -p $out/lib $out/include $out/lib/pkgconfig
    cp libbz2.a $out/lib/
    cp bzlib.h $out/include/

    # Create pkgconfig file for static linking discovery
    cat > $out/lib/pkgconfig/bzip2.pc <<EOF
prefix=$out
exec_prefix=\''${prefix}
libdir=\''${exec_prefix}/lib
includedir=\''${prefix}/include

Name: bzip2
Description: A high-quality block-sorting file compressor library
Version: ${bzip2.version}
Cflags: -I\''${includedir}
Libs: -L\''${libdir} -lbz2
EOF
    runHook postInstall
  '';
})

{
  lib,
  stdenv,

  # From scope
  distroName,
  compiler-rt,

  # Injected from nixpkgs
  xz,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${xz.pname}";
  inherit (xz) version src;

  nativeBuildInputs = [ compiler-rt.sysroot ];

  # xz uses autotools, not cmake/ninja
  dontUseCmakeConfigure = true;
  dontUseNinjaBuild = true;
  dontUseNinjaInstall = true;

  # Disable the default --disable-static from stdenv
  dontDisableStatic = true;

  configureFlags = [
    # Cross-compile: binaries target Ubuntu glibc, can't run on NixOS
    "--host=x86_64-linux-gnu"
    # Only build static library
    "--disable-shared"
    "--enable-static"
    # We only need liblzma, not the xz/lzma/etc binaries
    "--disable-xz"
    "--disable-xzdec"
    "--disable-lzmadec"
    "--disable-lzmainfo"
    "--disable-scripts"
    "--disable-doc"
  ];

  # Set up the toolchain for autotools
  preConfigure = ''
    export CC="${compiler-rt.sysroot}/bin/clang"
    export AR="${compiler-rt.sysroot}/bin/ar"
    export RANLIB="${compiler-rt.sysroot}/bin/ranlib"
  '';

  # Only install the library and headers we need
  postInstall = ''
    # Remove unnecessary files
    rm -rf $out/share
  '';

  passthru.sysroot = compiler-rt.sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ finalAttrs.finalPackage ];
  });
})

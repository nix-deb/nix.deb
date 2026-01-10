{
  lib,
  stdenv,

  # From scope
  distroName,
  compiler-rt,

  # Injected from nixpkgs
  zlib,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${zlib.pname}";
  inherit (zlib) version src;

  nativeBuildInputs = [ compiler-rt.sysroot.cmake ];

  cmakeFlags = [
    # Static libraries by default
    (lib.cmakeBool "BUILD_SHARED_LIBS" false)
  ];

  # Move pkgconfig from share to lib for consistency
  postInstall = ''
    if [ -d $out/share/pkgconfig ]; then
      mkdir -p $out/lib/pkgconfig
      mv $out/share/pkgconfig/* $out/lib/pkgconfig/
      rmdir $out/share/pkgconfig
    fi
  '';

  passthru.sysroot = compiler-rt.sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ finalAttrs.finalPackage ];
  });
})

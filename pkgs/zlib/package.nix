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

  passthru.sysroot = compiler-rt.sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ finalAttrs.finalPackage ];
  });
})

{
  lib,
  stdenv,

  # From scope
  distroName,
  csysroot,

  # Injected from nixpkgs
  brotli,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${brotli.pname}";
  inherit (brotli) version src;

  nativeBuildInputs = [ csysroot.cmake ];

  cmakeFlags = [
    (lib.cmakeBool "BUILD_SHARED_LIBS" false)
    (lib.cmakeBool "BROTLI_BUILD_TOOLS" false)
  ];
})

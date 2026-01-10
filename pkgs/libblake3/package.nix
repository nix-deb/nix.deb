{
  lib,
  stdenv,

  # From scope
  distroName,
  cxxsysroot,

  # Injected from nixpkgs
  libblake3,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${libblake3.pname}";
  inherit (libblake3) version src;

  sourceRoot = "${finalAttrs.src.name}/c";

  nativeBuildInputs = [ cxxsysroot.cmake ];

  cmakeFlags = [
    # Static libraries by default
    (lib.cmakeBool "BUILD_SHARED_LIBS" false)
  ];
})

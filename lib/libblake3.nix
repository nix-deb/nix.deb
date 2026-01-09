{
  lib,
  stdenv,
  cmake,
  ninja,

  # From scope
  distroName,
  libcxx,

  # Injected from nixpkgs
  libblake3,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${libblake3.pname}";
  inherit (libblake3) version src;

  sourceRoot = "${finalAttrs.src.name}/c";

  nativeBuildInputs = [
    cmake
    ninja
    libcxx.sysroot
  ];

  cmakeFlags = [
    # Static libraries by default
    (lib.cmakeBool "BUILD_SHARED_LIBS" false)
  ];

  passthru.sysroot = libcxx.sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ finalAttrs.finalPackage ];
  });
})

{
  lib,
  stdenv,

  # From scope
  distroName,
  compiler-rt,

  # Injected from nixpkgs
  aws-c-common,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${aws-c-common.pname}";
  inherit (aws-c-common) version src;

  nativeBuildInputs = [ compiler-rt.sysroot.cmake ];

  cmakeFlags = [
    (lib.cmakeBool "BUILD_SHARED_LIBS" false)
    (lib.cmakeBool "BUILD_TESTING" false)
  ];

  passthru.sysroot = compiler-rt.sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ finalAttrs.finalPackage ];
  });
})

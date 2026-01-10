{
  lib,
  stdenv,

  # From scope
  distroName,
  aws-c-common,

  # Injected from nixpkgs
  aws-checksums,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${aws-checksums.pname}";
  inherit (aws-checksums) version src;

  nativeBuildInputs = [ aws-c-common.sysroot.cmake ];

  cmakeFlags = [
    (lib.cmakeBool "BUILD_SHARED_LIBS" false)
    (lib.cmakeBool "BUILD_TESTING" false)
  ];

  passthru.sysroot = aws-c-common.sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ finalAttrs.finalPackage ];
  });
})

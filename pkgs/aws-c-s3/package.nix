{
  lib,
  stdenv,

  # From scope
  distroName,
  aws-c-auth,
  aws-checksums,

  # Injected from nixpkgs
  aws-c-s3,
}:

let
  # aws-c-auth already has aws-c-http
  # Add aws-checksums
  combinedSysroot = aws-c-auth.sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ aws-checksums ];
  });
in
stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${aws-c-s3.pname}";
  inherit (aws-c-s3) version src;

  nativeBuildInputs = [ combinedSysroot.cmake ];

  cmakeFlags = [
    (lib.cmakeBool "BUILD_SHARED_LIBS" false)
    (lib.cmakeBool "BUILD_TESTING" false)
  ];

  passthru.sysroot = combinedSysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ finalAttrs.finalPackage ];
  });
})

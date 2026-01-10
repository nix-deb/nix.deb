{
  lib,
  stdenv,

  # From scope
  distroName,
  aws-crt-cpp,
  curl,
  zlib,

  # Injected from nixpkgs
  aws-sdk-cpp,
}:

let
  # aws-crt-cpp.sysroot already has libcxx, openssl, and all AWS C libs
  # Add curl and zlib
  combinedSysroot = aws-crt-cpp.sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ curl zlib ];
  });
in
stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${aws-sdk-cpp.pname}";
  inherit (aws-sdk-cpp) version src;

  nativeBuildInputs = [ combinedSysroot.cmake ];

  cmakeFlags = [
    (lib.cmakeBool "BUILD_SHARED_LIBS" false)
    (lib.cmakeBool "BUILD_TESTING" false)
    (lib.cmakeBool "AUTORUN_UNIT_TESTS" false)

    # Use pre-built dependencies instead of building from submodules
    (lib.cmakeBool "BUILD_DEPS" false)

    # Use CRT (aws-crt-cpp) as the HTTP client
    (lib.cmakeBool "USE_CRT_HTTP_CLIENT" true)

    # Build only the components needed for Nix S3 binary caches
    (lib.cmakeFeature "BUILD_ONLY" "s3;transfer;identity-management;cognito-identity;sts")
  ];

  passthru.sysroot = combinedSysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ finalAttrs.finalPackage ];
  });
})

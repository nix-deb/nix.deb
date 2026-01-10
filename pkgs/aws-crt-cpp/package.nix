{
  lib,
  stdenv,

  # From scope
  distroName,
  libcxx,
  openssl,
  aws-c-common,
  aws-checksums,
  aws-c-cal,
  s2n-tls,
  aws-c-io,
  aws-c-compression,
  aws-c-sdkutils,
  aws-c-http,
  aws-c-auth,
  aws-c-s3,
  aws-c-mqtt,
  aws-c-event-stream,

  # Injected from nixpkgs
  aws-crt-cpp,
}:

let
  # Combine libcxx.sysroot with all AWS C libraries
  combinedSysroot = libcxx.sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [
      openssl
      aws-c-common
      aws-checksums
      aws-c-cal
      s2n-tls
      aws-c-io
      aws-c-compression
      aws-c-sdkutils
      aws-c-http
      aws-c-auth
      aws-c-s3
      aws-c-mqtt
      aws-c-event-stream
    ];
  });
in
stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${aws-crt-cpp.pname}";
  inherit (aws-crt-cpp) version src;

  nativeBuildInputs = [ combinedSysroot.cmake ];

  cmakeFlags = [
    (lib.cmakeBool "BUILD_SHARED_LIBS" false)
    (lib.cmakeBool "BUILD_TESTING" false)
    # Use pre-built dependencies instead of building from submodules
    (lib.cmakeBool "BUILD_DEPS" false)
  ];

  passthru.sysroot = combinedSysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ finalAttrs.finalPackage ];
  });
})

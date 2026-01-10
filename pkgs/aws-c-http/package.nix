{
  lib,
  stdenv,

  # From scope
  distroName,
  aws-c-io,
  aws-c-compression,

  # Injected from nixpkgs
  aws-c-http,
}:

let
  # Combine aws-c-io (has aws-c-cal, s2n-tls, openssl, aws-c-common) with aws-c-compression
  combinedSysroot = aws-c-io.sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ aws-c-compression ];
  });
in
stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${aws-c-http.pname}";
  inherit (aws-c-http) version src;

  nativeBuildInputs = [ combinedSysroot.cmake ];

  cmakeFlags = [
    (lib.cmakeBool "BUILD_SHARED_LIBS" false)
    (lib.cmakeBool "BUILD_TESTING" false)
  ];

  passthru.sysroot = combinedSysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ finalAttrs.finalPackage ];
  });
})

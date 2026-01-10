{
  lib,
  stdenv,

  # From scope
  distroName,
  aws-c-http,
  aws-c-sdkutils,

  # Injected from nixpkgs
  aws-c-auth,
}:

let
  # aws-c-http already has aws-c-io -> aws-c-cal (which we need)
  # Just add aws-c-sdkutils
  combinedSysroot = aws-c-http.sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ aws-c-sdkutils ];
  });
in
stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${aws-c-auth.pname}";
  inherit (aws-c-auth) version src;

  nativeBuildInputs = [ combinedSysroot.cmake ];

  cmakeFlags = [
    (lib.cmakeBool "BUILD_SHARED_LIBS" false)
    (lib.cmakeBool "BUILD_TESTING" false)
  ];

  passthru.sysroot = combinedSysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ finalAttrs.finalPackage ];
  });
})

{
  lib,
  stdenv,

  # From scope
  distroName,
  aws-c-common,
  openssl,

  # Injected from nixpkgs
  aws-c-cal,
}:

let
  # Create combined sysroot with aws-c-common and openssl
  combinedSysroot = aws-c-common.sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ openssl ];
  });
in
stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${aws-c-cal.pname}";
  inherit (aws-c-cal) version src;

  nativeBuildInputs = [ combinedSysroot.cmake ];

  cmakeFlags = [
    (lib.cmakeBool "BUILD_SHARED_LIBS" false)
    (lib.cmakeBool "BUILD_TESTING" false)
    (lib.cmakeBool "USE_OPENSSL" true)
  ];

  passthru.sysroot = combinedSysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ finalAttrs.finalPackage ];
  });
})

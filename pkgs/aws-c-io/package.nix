{
  lib,
  stdenv,

  # From scope
  distroName,
  aws-c-cal,
  s2n-tls,

  # Injected from nixpkgs
  aws-c-io,
}:

let
  # Create combined sysroot with aws-c-cal (includes aws-c-common, openssl) and s2n-tls
  combinedSysroot = aws-c-cal.sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ s2n-tls ];
  });
in
stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${aws-c-io.pname}";
  inherit (aws-c-io) version src;

  nativeBuildInputs = [ combinedSysroot.cmake ];

  cmakeFlags = [
    (lib.cmakeBool "BUILD_SHARED_LIBS" false)
    (lib.cmakeBool "BUILD_TESTING" false)
    # USE_S2N is auto-detected on Linux, but explicit doesn't hurt
  ];

  passthru.sysroot = combinedSysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ finalAttrs.finalPackage ];
  });
})

{
  lib,
  stdenv,

  # From scope
  distroName,
  openssl,

  # Injected from nixpkgs
  s2n-tls,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${s2n-tls.pname}";
  inherit (s2n-tls) version src;

  nativeBuildInputs = [ openssl.sysroot.cmake ];

  cmakeFlags = [
    # Static library only
    (lib.cmakeBool "BUILD_SHARED_LIBS" false)

    # Disable tests
    (lib.cmakeBool "BUILD_TESTING" false)

    # Don't treat warnings as errors (may fail with different compiler versions)
    (lib.cmakeBool "UNSAFE_TREAT_WARNINGS_AS_ERRORS" false)
  ];

  passthru.sysroot = openssl.sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ finalAttrs.finalPackage ];
  });
})

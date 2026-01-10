{
  lib,
  stdenv,

  # From scope
  distroName,
  aws-c-http,

  # Injected from nixpkgs
  aws-c-mqtt,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${aws-c-mqtt.pname}";
  inherit (aws-c-mqtt) version src;

  # aws-c-http already has aws-c-io
  nativeBuildInputs = [ aws-c-http.sysroot.cmake ];

  cmakeFlags = [
    (lib.cmakeBool "BUILD_SHARED_LIBS" false)
    (lib.cmakeBool "BUILD_TESTING" false)
  ];

  passthru.sysroot = aws-c-http.sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ finalAttrs.finalPackage ];
  });
})

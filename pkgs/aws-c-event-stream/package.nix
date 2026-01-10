{
  lib,
  stdenv,

  # From scope
  distroName,
  aws-c-io,
  aws-checksums,

  # Injected from nixpkgs
  aws-c-event-stream,
}:

let
  # Combine aws-c-io with aws-checksums
  combinedSysroot = aws-c-io.sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ aws-checksums ];
  });
in
stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${aws-c-event-stream.pname}";
  inherit (aws-c-event-stream) version src;

  nativeBuildInputs = [ combinedSysroot.cmake ];

  cmakeFlags = [
    (lib.cmakeBool "BUILD_SHARED_LIBS" false)
    (lib.cmakeBool "BUILD_TESTING" false)
  ];

  passthru.sysroot = combinedSysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ finalAttrs.finalPackage ];
  });
})

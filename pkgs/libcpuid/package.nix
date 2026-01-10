{
  lib,
  stdenv,

  # From scope
  distroName,
  csysroot,

  # Injected from nixpkgs
  libcpuid,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${libcpuid.pname}";
  inherit (libcpuid) version src;

  nativeBuildInputs = [ csysroot.cmake ];

  cmakeFlags = [
    (lib.cmakeBool "BUILD_SHARED_LIBS" false)
    (lib.cmakeBool "LIBCPUID_BUILD_DRIVERS" false)
    (lib.cmakeBool "LIBCPUID_ENABLE_TESTS" false)
  ];

  postInstall = ''
    # Remove cpuid_tool binary (not needed)
    rm -rf $out/bin
  '';
})

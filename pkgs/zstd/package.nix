{
  lib,
  stdenv,

  # From scope
  distroName,
  csysroot,

  # Injected from nixpkgs
  zstd,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${zstd.pname}";
  inherit (zstd) version src;

  nativeBuildInputs = [ csysroot.cmake ];

  cmakeDir = "../build/cmake";

  # Remove CXX from project() languages - csysroot doesn't have C++ runtime
  # CXX is only needed for contrib/tests which we disable anyway
  postPatch = ''
    substituteInPlace build/cmake/CMakeLists.txt \
      --replace-fail "LANGUAGES C   # Main library is in C" "LANGUAGES C" \
      --replace-fail "            ASM # And ASM" "" \
      --replace-fail "            CXX # Testing contributed code also utilizes CXX" ""
  '';

  cmakeFlags = [
    (lib.cmakeBool "ZSTD_BUILD_SHARED" false)
    (lib.cmakeBool "ZSTD_BUILD_STATIC" true)
    (lib.cmakeBool "ZSTD_BUILD_PROGRAMS" false)
    (lib.cmakeBool "ZSTD_BUILD_TESTS" false)
    (lib.cmakeBool "ZSTD_BUILD_CONTRIB" false)
    (lib.cmakeBool "ZSTD_LEGACY_SUPPORT" false)
  ];
})

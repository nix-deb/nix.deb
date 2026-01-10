{
  lib,
  stdenv,

  # From scope
  distroName,
  csysroot,

  # Injected from nixpkgs
  pcre2,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${pcre2.pname}";
  inherit (pcre2) version src;

  nativeBuildInputs = [ csysroot.cmake ];

  cmakeFlags = [
    (lib.cmakeBool "BUILD_SHARED_LIBS" false)
    (lib.cmakeBool "BUILD_STATIC_LIBS" true)
    (lib.cmakeBool "PCRE2_BUILD_PCRE2GREP" false)
    (lib.cmakeBool "PCRE2_BUILD_TESTS" false)
    (lib.cmakeBool "PCRE2_BUILD_PCRE2_8" true)
    (lib.cmakeBool "PCRE2_BUILD_PCRE2_16" true)
    (lib.cmakeBool "PCRE2_BUILD_PCRE2_32" true)
    (lib.cmakeBool "PCRE2_SUPPORT_JIT" true)
    # pcre2 generates .pc files expecting relative CMAKE_INSTALL_LIBDIR,
    # but nixpkgs sets it absolute. Override to relative "lib".
    (lib.cmakeFeature "CMAKE_INSTALL_LIBDIR" "lib")
  ];

  postInstall = ''
    # Remove bin/ directory (contains pcre2-config script we don't need)
    rm -rf $out/bin
  '';
})

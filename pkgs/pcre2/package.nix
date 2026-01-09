{
  lib,
  stdenv,

  # From scope
  distroName,
  compiler-rt,

  # Injected from nixpkgs
  pcre2,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${pcre2.pname}";
  inherit (pcre2) version src;

  nativeBuildInputs = [ compiler-rt.sysroot.cmake ];

  cmakeFlags = [
    (lib.cmakeBool "BUILD_SHARED_LIBS" false)
    (lib.cmakeBool "BUILD_STATIC_LIBS" true)
    (lib.cmakeBool "PCRE2_BUILD_PCRE2GREP" false)
    (lib.cmakeBool "PCRE2_BUILD_TESTS" false)
    (lib.cmakeBool "PCRE2_BUILD_PCRE2_8" true)
    (lib.cmakeBool "PCRE2_BUILD_PCRE2_16" true)
    (lib.cmakeBool "PCRE2_BUILD_PCRE2_32" true)
    (lib.cmakeBool "PCRE2_SUPPORT_JIT" true)
  ];

  postInstall = ''
    # Remove bin/ directory (contains pcre2-config script we don't need)
    rm -rf $out/bin

    # Fix pkgconfig files: CMake generates paths with // when prefix is absolute
    for pc in $out/lib/pkgconfig/*.pc; do
      sed -i 's|//|/|g' "$pc"
    done
  '';

  passthru.sysroot = compiler-rt.sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ finalAttrs.finalPackage ];
  });
})

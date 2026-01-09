{
  lib,
  stdenv,

  # From scope
  distroName,
  libcxx,

  # Injected from nixpkgs
  toml11,
}:

# toml11 is a header-only C++ library - no compilation needed
stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${toml11.pname}";
  inherit (toml11) version src;

  nativeBuildInputs = [ libcxx.sysroot.cmake ];

  cmakeFlags = [
    (lib.cmakeBool "toml11_BUILD_TEST" false)
    (lib.cmakeBool "toml11_BUILD_EXAMPLES" false)
  ];

  passthru.sysroot = libcxx.sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ finalAttrs.finalPackage ];
  });
})

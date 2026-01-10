{
  lib,
  stdenv,

  # From scope
  distroName,
  cxxsysroot,

  # Injected from nixpkgs
  toml11,
}:

# toml11 is a header-only C++ library - no compilation needed
stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${toml11.pname}";
  inherit (toml11) version src;

  nativeBuildInputs = [ cxxsysroot.cmake ];

  cmakeFlags = [
    (lib.cmakeBool "toml11_BUILD_TEST" false)
    (lib.cmakeBool "toml11_BUILD_EXAMPLES" false)
  ];
})

{
  lib,
  stdenv,

  # From scope
  distroName,
  libcxx,

  # Injected from nixpkgs
  nlohmann_json,
}:

# nlohmann_json is a header-only C++ library - no compilation needed
stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${nlohmann_json.pname}";
  inherit (nlohmann_json) version src;

  nativeBuildInputs = [ libcxx.sysroot.cmake ];

  cmakeFlags = [
    (lib.cmakeBool "JSON_BuildTests" false)
    (lib.cmakeBool "JSON_MultipleHeaders" true)
    (lib.cmakeBool "JSON_Install" true)
  ];

  # Fix broken pkgconfig file (double slashes in paths)
  postInstall = ''
    rm -rf $out/share/pkgconfig
  '';

  passthru.sysroot = libcxx.sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ finalAttrs.finalPackage ];
  });
})

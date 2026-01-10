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
  # The issue is CMAKE_INSTALL_INCLUDEDIR is an absolute path, but the .pc.in template
  # uses ${prefix}/${CMAKE_INSTALL_INCLUDEDIR}. Use sed to fix it.
  postInstall = ''
    substituteInPlace $out/share/pkgconfig/nlohmann_json.pc \
      --replace-fail '${"\${prefix}"}/' ""

    # Move pkgconfig to lib/ for standard discovery
    mkdir -p $out/lib
    mv $out/share/pkgconfig $out/lib/
  '';

  passthru.sysroot = libcxx.sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ finalAttrs.finalPackage ];
  });
})

{
  lib,
  stdenv,
  buildPackages,

  # From scope
  distroName,
  # curl and its transitive dependencies (not in nix-util.sysroot)
  curl,
  nghttp2,
  libssh2,
  zstd,
  libidn2,
  libunistring,
  zlib,
  # Additional nix-store dependencies
  libseccomp,
  sqlite,
  nix-util,
}:

let
  nix = buildPackages.nixVersions.nix_2_32;

  # Start from nix-util.sysroot (which has nix-util + libblake3, boost, openssl, libarchive, libsodium, brotli, libcpuid, nlohmann_json)
  # and add curl plus its dependencies that aren't already in nix-util.sysroot
  sysroot = nix-util.sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [
      # curl and its dependencies not already in nix-util.sysroot
      # (openssl and brotli are already there)
      curl
      nghttp2
      libssh2
      zstd
      libidn2
      libunistring
      zlib
      # Additional nix-store dependencies
      libseccomp
      sqlite
    ];
  });
in

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-nix-store";
  inherit (nix) version;
  src = nix.src;

  sourceRoot = "${finalAttrs.src.name}/src/libstore";

  nativeBuildInputs = [ sysroot.meson ];

  # Replace the symlink with the actual directory
  postUnpack = ''
    rm $sourceRoot/nix-meson-build-support
    cp -r ${finalAttrs.src}/nix-meson-build-support $sourceRoot/
  '';

  __structuredAttrs = true;

  mesonFlags = [
    "--default-library=static"
    "-Dseccomp-sandboxing=enabled"
  ];

  preConfigure = ''
    # Disable precompiled headers (they require special handling in cross-compilation)
    substituteInPlace nix-meson-build-support/common/meson.build \
      --replace-fail "do_pch = cxx.get_id() == 'clang'" "do_pch = false"

    # Disable prelinking (meson's prelink feature only works with GCC, not clang)
    substituteInPlace meson.build \
      --replace-fail "prelink : true," "prelink : false,"
  '';

  postInstall = ''
    # Remove bin/ if it exists to avoid sysroot conflicts
    rm -rf $out/bin
  '';

  passthru.sysroot = sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ finalAttrs.finalPackage ];
  });
})

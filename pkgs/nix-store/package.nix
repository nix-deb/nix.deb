{
  lib,
  stdenv,
  buildPackages,

  # From scope
  distroName,
  cxxsysroot,
  # nix-util and its dependencies
  nix-util,
  libblake3,
  boost,
  zlib,
  openssl,
  libarchive,
  libsodium,
  brotli,
  libcpuid,
  nlohmann_json,
  # libarchive dependencies (for static linking)
  acl,
  attr,
  bzip2,
  xz,
  zstd,
  # curl and its dependencies
  curl,
  nghttp2,
  libssh2,
  libidn2,
  libunistring,
  # Additional nix-store dependencies
  libseccomp,
  sqlite,
}:

let
  nix = buildPackages.nixVersions.nix_2_32;

  # Build a sysroot with all dependencies for nix-store
  sysroot = cxxsysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [
      # nix-util and its dependencies
      nix-util
      libblake3
      boost
      zlib
      openssl
      libarchive
      libsodium
      brotli
      libcpuid
      nlohmann_json
      # libarchive dependencies needed for static linking
      acl
      attr
      bzip2
      xz
      zstd
      # curl and its dependencies
      curl
      nghttp2
      libssh2
      libunistring
      libidn2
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
})

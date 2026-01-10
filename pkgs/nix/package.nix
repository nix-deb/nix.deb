{
  lib,
  stdenv,
  buildPackages,

  # Injected from nixpkgs (ignored, we use nixVersions.nix_2_32)
  nix,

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
  # nix-store dependencies
  libseccomp,
  sqlite,
  nix-store,
  # nix-fetchers dependencies
  pcre2,
  libgit2,
  nix-fetchers,
  # nix-expr dependencies
  boehmgc,
  toml11,
  nix-expr,
  # nix-flake and nix-main
  nix-flake,
  nix-main,
  # nix-cmd dependencies
  lowdown,
  ncurses,
  editline,
  nix-cmd,
}:

let
  nixSrc = buildPackages.nixVersions.nix_2_32;

  # Build a sysroot with all dependencies for nix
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
      # nix-store dependencies
      libseccomp
      sqlite
      nix-store
      # nix-fetchers dependencies
      pcre2
      libgit2
      nix-fetchers
      # nix-expr dependencies
      boehmgc
      toml11
      nix-expr
      # nix-flake and nix-main
      nix-flake
      nix-main
      # nix-cmd dependencies
      lowdown
      ncurses
      editline
      nix-cmd
    ];
  });
in

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-nix";
  inherit (nixSrc) version;
  src = nixSrc.src;

  sourceRoot = "${finalAttrs.src.name}/src/nix";

  nativeBuildInputs = [ sysroot.meson ];

  # Replace symlinks with actual directories
  postUnpack = ''
    rm $sourceRoot/nix-meson-build-support
    cp -r ${finalAttrs.src}/nix-meson-build-support $sourceRoot/

    rm $sourceRoot/doc
    cp -r ${finalAttrs.src}/doc $sourceRoot/

    rm $sourceRoot/scripts
    cp -r ${finalAttrs.src}/scripts $sourceRoot/

    rm $sourceRoot/misc
    cp -r ${finalAttrs.src}/misc $sourceRoot/
  '';

  __structuredAttrs = true;

  preConfigure = ''
    # Disable precompiled headers (they require special handling in cross-compilation)
    substituteInPlace nix-meson-build-support/common/meson.build \
      --replace-fail "do_pch = cxx.get_id() == 'clang'" "do_pch = false"
  '';
})

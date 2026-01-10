{
  lib,
  stdenv,
  buildPackages,

  # From scope
  distroName,
  # libgit2 dependencies not already in nix-store.sysroot
  pcre2,
  libgit2,
  nix-store,
}:

let
  nix = buildPackages.nixVersions.nix_2_32;

  # Start from nix-store.sysroot and add libgit2 with its remaining dependencies
  # nix-store.sysroot already has libssh2, openssl, and zlib (through curl)
  # so we only need to add pcre2 and libgit2
  sysroot = nix-store.sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [
      pcre2
      libgit2
    ];
  });
in

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-nix-fetchers";
  inherit (nix) version;
  src = nix.src;

  sourceRoot = "${finalAttrs.src.name}/src/libfetchers";

  nativeBuildInputs = [ sysroot.meson ];

  # Replace the symlink with the actual directory
  postUnpack = ''
    rm $sourceRoot/nix-meson-build-support
    cp -r ${finalAttrs.src}/nix-meson-build-support $sourceRoot/
  '';

  __structuredAttrs = true;

  mesonFlags = [
    "--default-library=static"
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

{
  lib,
  stdenv,
  buildPackages,

  # From scope
  distroName,
  libcxx,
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
}:

let
  nix = buildPackages.nixVersions.nix_2_32;

  sysroot = libcxx.sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [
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
    ];
  });
in

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-nix-util";
  inherit (nix) version;
  src = nix.src;

  sourceRoot = "${finalAttrs.src.name}/src/libutil";

  nativeBuildInputs = [ sysroot.meson ];

  # Replace the symlink with the actual directory
  postUnpack = ''
    rm $sourceRoot/nix-meson-build-support
    cp -r ${finalAttrs.src}/nix-meson-build-support $sourceRoot/
  '';

  __structuredAttrs = true;

  mesonFlags = [
    "--default-library=static"
    "-Dcpuid=enabled"
  ];

  preConfigure = ''
    # Disable precompiled headers (they require special handling in cross-compilation)
    substituteInPlace nix-meson-build-support/common/meson.build \
      --replace-fail "do_pch = cxx.get_id() == 'clang'" "do_pch = false"

    # Disable prelinking (meson's prelink feature only works with GCC, not clang)
    substituteInPlace meson.build \
      --replace-fail "prelink : true," "prelink : false,"

    # Fix missing <algorithm> include for std::sort (libc++ doesn't include it transitively like libstdc++)
    substituteInPlace include/nix/util/hilite.hh \
      --replace-fail "#include <regex>" $'#include <regex>\n#include <algorithm>'

    # Fix close_range syscall for Ubuntu Focal (glibc 2.31 doesn't have close_range or SYS_close_range)
    # Define the syscall number manually if needed (436 for x86_64)
    substituteInPlace unix/file-descriptor.cc \
      --replace-fail '#if defined(__linux__) || defined(__FreeBSD__)
static int unix_close_range(unsigned int first, unsigned int last, int flags)
{
#  if !HAVE_CLOSE_RANGE
    return syscall(SYS_close_range, first, last, (unsigned int) flags);
#  else
    return close_range(first, last, flags);
#  endif
}
#endif' '#if defined(__linux__) || defined(__FreeBSD__)
#ifndef SYS_close_range
#define SYS_close_range 436  // x86_64 syscall number for close_range
#endif
static int unix_close_range(unsigned int first, unsigned int last, int flags)
{
#  if !HAVE_CLOSE_RANGE
    return syscall(SYS_close_range, first, last, (unsigned int) flags);
#  else
    return close_range(first, last, flags);
#  endif
}
#endif'
  '';

  postInstall = ''
    # Remove bin/ if it exists to avoid sysroot conflicts
    rm -rf $out/bin
  '';

  passthru.sysroot = sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ finalAttrs.finalPackage ];
  });
})

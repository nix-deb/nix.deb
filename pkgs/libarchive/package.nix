{
  lib,
  stdenv,

  # From scope
  distroName,
  openssl,
  bzip2,
  xz,
  zstd,
  acl,
  attr,

  # Injected from nixpkgs
  libarchive,
}:

# libarchive needs: zlib, bzip2, xz/lzma, zstd for compression
# openssl.sysroot already includes zlib, so we just add the other compression libs
# acl and attr for ACL/xattr support (acl depends on attr)
let
  sysroot = openssl.sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ bzip2 xz zstd attr acl ];
  });
in

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${libarchive.pname}";
  inherit (libarchive) version src;

  nativeBuildInputs = [ sysroot.cmake ];

  cmakeFlags = [
    # Build configuration - static library only
    (lib.cmakeBool "BUILD_SHARED_LIBS" false)

    # Disable all CLI tools (bsdtar, bsdcpio, bsdcat, bsdunzip)
    # This avoids bin/ conflicts with sysroot
    (lib.cmakeBool "ENABLE_TAR" false)
    (lib.cmakeBool "ENABLE_CPIO" false)
    (lib.cmakeBool "ENABLE_CAT" false)
    (lib.cmakeBool "ENABLE_UNZIP" false)

    # Disable tests
    (lib.cmakeBool "ENABLE_TEST" false)

    # Enable compression libraries we have available
    (lib.cmakeBool "ENABLE_ZLIB" true)    # gzip - via openssl.sysroot
    (lib.cmakeBool "ENABLE_BZip2" true)   # bzip2
    (lib.cmakeBool "ENABLE_LZMA" true)    # xz/lzma
    (lib.cmakeBool "ENABLE_ZSTD" true)    # zstd

    # Disable compression libraries we don't have
    (lib.cmakeBool "ENABLE_LZ4" false)
    (lib.cmakeBool "ENABLE_LIBB2" false)  # BLAKE2
    (lib.cmakeBool "ENABLE_LZO" false)

    # Enable OpenSSL for cryptographic hashes (MD5, SHA1, SHA256, etc.)
    # Used by some archive formats for verification
    (lib.cmakeBool "ENABLE_OPENSSL" true)

    # Disable other crypto backends
    (lib.cmakeBool "ENABLE_MBEDTLS" false)
    (lib.cmakeBool "ENABLE_NETTLE" false)
    (lib.cmakeBool "ENABLE_CNG" false)    # Windows only

    # Disable XML libraries (needed for XAR format)
    # We don't have libxml2 or expat built yet
    (lib.cmakeBool "ENABLE_LIBXML2" false)
    (lib.cmakeBool "ENABLE_EXPAT" false)

    # Disable iconv - not needed for Nix's use case
    (lib.cmakeBool "ENABLE_ICONV" false)

    # Enable extended attributes - uses glibc's sys/xattr.h (no extra library needed)
    (lib.cmakeBool "ENABLE_XATTR" true)

    # Enable ACLs - uses libacl/libattr
    (lib.cmakeBool "ENABLE_ACL" true)

    # Disable PCRE - use libc regex
    (lib.cmakeBool "ENABLE_PCREPOSIX" false)
    (lib.cmakeBool "ENABLE_PCRE2POSIX" false)
  ];

  # Fix pkgconfig to use Requires.private for proper transitive dependency resolution
  # This allows pkg-config --libs --static to find all needed libraries
  postInstall = ''
    substituteInPlace $out/lib/pkgconfig/libarchive.pc \
      --replace-fail "Requires.private:" "Requires.private: zlib bzip2 liblzma libzstd libcrypto libacl"
  '';

  passthru.sysroot = sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ finalAttrs.finalPackage ];
  });
})

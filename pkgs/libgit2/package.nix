{
  lib,
  stdenv,

  # From scope
  distroName,
  libssh2,
  pcre2,

  # Injected from nixpkgs
  libgit2,
}:

# libgit2 needs: openssl (TLS), zlib (compression), libssh2 (SSH transport), pcre2 (regex)
# libssh2.sysroot already includes openssl and zlib, so we just need to add pcre2
let
  sysroot = libssh2.sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ pcre2 ];
  });
in

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${libgit2.pname}";
  inherit (libgit2) version src;

  nativeBuildInputs = [ sysroot.cmake ];

  cmakeFlags = [
    # Build configuration - static library only, no tools
    (lib.cmakeBool "BUILD_SHARED_LIBS" false)
    (lib.cmakeBool "BUILD_TESTS" false)
    (lib.cmakeBool "BUILD_CLI" false)
    (lib.cmakeBool "BUILD_EXAMPLES" false)
    (lib.cmakeBool "BUILD_FUZZERS" false)

    # Enable SSH support via libssh2 (for git+ssh:// URLs)
    (lib.cmakeFeature "USE_SSH" "libssh2")

    # Enable HTTPS support via OpenSSL (for https:// URLs)
    (lib.cmakeFeature "USE_HTTPS" "OpenSSL")

    # Use PCRE2 for regex (matches nixpkgs configuration)
    (lib.cmakeFeature "REGEX_BACKEND" "pcre2")

    # Use builtin HTTP parser (no external dependency needed)
    (lib.cmakeFeature "USE_HTTP_PARSER" "builtin")

    # SHA1 with collision detection (same as git uses, protects against SHAttered attack)
    (lib.cmakeFeature "USE_SHA1" "CollisionDetection")

    # SHA256 via OpenSSL (for future SHA256 support)
    (lib.cmakeFeature "USE_SHA256" "OpenSSL")

    # Enable threading for parallel operations (Nix uses this for revCount)
    (lib.cmakeBool "USE_THREADS" true)

    # Enable nanosecond timestamps for better file tracking
    (lib.cmakeBool "USE_NSEC" true)

    # Disable GSSAPI/Kerberos (not needed for Nix)
    (lib.cmakeBool "USE_GSSAPI" false)

    # Disable experimental SHA256 API (not stable yet)
    (lib.cmakeBool "EXPERIMENTAL_SHA256" false)

    # Enable reproducible builds
    (lib.cmakeBool "ENABLE_REPRODUCIBLE_BUILDS" true)
  ];

  # Fix pkgconfig to include libssh2 in Requires.private for proper static linking
  # The generated .pc file has libssh2 in Libs.private but not Requires.private
  postInstall = ''
    substituteInPlace $out/lib/pkgconfig/libgit2.pc \
      --replace-fail "Requires.private: openssl" "Requires.private: libssh2 openssl"
  '';

  passthru.sysroot = sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ finalAttrs.finalPackage ];
  });
})

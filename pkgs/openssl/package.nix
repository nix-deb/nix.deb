{
  lib,
  stdenv,
  perl,

  # From scope
  distroName,
  zlib,

  # Injected from nixpkgs
  openssl,

  # Runtime SSL directory - where OpenSSL looks for certs/config at runtime.
  # Default to /etc/ssl (Ubuntu default). For the .deb package, this will
  # likely be /usr/share/nix/openssl to avoid conflicts with system OpenSSL.
  sslRuntimeDir ? "/etc/ssl",
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${openssl.pname}";
  inherit (openssl) version src;

  __structuredAttrs = true;

  nativeBuildInputs = [
    zlib.sysroot.make
    perl
  ];

  postPatch = ''
    # Patch mkbuildinf.pl to not embed the full compiler path.
    # Original: "compiler: /nix/store/.../bin/clang -fPIC ..."
    # Patched:  "compiler: clang"
    substituteInPlace util/mkbuildinf.pl \
      --replace-fail "join(' ', @ARGV)" '"clang"'

    # Patch cversion.c to return N/A for ENGINESDIR and MODULESDIR.
    # These would otherwise embed $out paths, creating self-references.
    # Since we build with no-module and no-dynamic-engine, these aren't used.
    substituteInPlace crypto/cversion.c \
      --replace-fail \
        'return "ENGINESDIR: \"" ENGINESDIR "\"";' \
        'return "ENGINESDIR: N/A";' \
      --replace-fail \
        'return "MODULESDIR: \"" MODULESDIR "\"";' \
        'return "MODULESDIR: N/A";'

    # Also patch defaults.c which provides ossl_get_enginesdir() and ossl_get_modulesdir().
    # These functions are used by engine/module loading code.
    substituteInPlace crypto/defaults.c \
      --replace-fail 'return ENGINESDIR;' 'return NULL;' \
      --replace-fail 'return MODULESDIR;' 'return NULL;'
  '';

  # OpenSSL uses its own Configure script (Perl-based), not autotools
  configureScript = "./Configure";

  configureFlags = [
    # Target platform
    "linux-x86_64"

    # Output paths
    "--libdir=lib"
    # OPENSSLDIR is the runtime path for certs/config.
    # This path is embedded in the library and used at runtime for:
    # - X509_get_default_cert_dir() -> OPENSSLDIR/certs
    # - X509_get_default_cert_file() -> OPENSSLDIR/cert.pem
    # - openssl.cnf location
    "--openssldir=${sslRuntimeDir}"

    # Static build only
    "no-shared"
    "no-module"

    # No binaries or documentation
    "no-apps"
    "no-tests"
    "no-docs"

    # Disable dynamic engine loading (static build)
    "no-dynamic-engine"

    # Disable certificate transparency (avoids CTLOG_FILE reference)
    "no-ct"

    # Disable afalgeng (afalg kernel engine)
    "no-afalgeng"

    # Enable optimized EC primitives on x86_64
    "enable-ec_nistp_64_gcc_128"

    # Enable zlib compression support
    "zlib"
  ];

  enableParallelBuilding = true;

  # Only install software (libs, headers, pkgconfig, cmake).
  # Skip install_ssldirs which tries to create directories at OPENSSLDIR.
  installTargets = [ "install_sw" ];

  postInstall = ''
    # Remove bin dir because it is empty
    rmdir $out/bin
  '';

  passthru.sysroot = zlib.sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ finalAttrs.finalPackage ];
  });
})

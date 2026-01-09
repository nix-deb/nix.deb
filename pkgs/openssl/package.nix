{
  lib,
  stdenv,
  perl,
  removeReferencesTo,

  # From scope
  distroName,
  compiler-rt,
  zlib,

  # Injected from nixpkgs
  openssl,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${openssl.pname}";
  inherit (openssl) version src;

  __structuredAttrs = true;

  nativeBuildInputs = [
    compiler-rt.sysroot
    perl
    removeReferencesTo
  ];

  # OpenSSL uses its own Configure script (Perl-based), not autotools
  configureScript = "./Configure";

  configureFlags = [
    # Target platform
    "linux-x86_64"

    # Output paths
    "--libdir=lib"
    # OPENSSLDIR is the runtime path for certs/config - use /etc/ssl for Ubuntu compatibility
    # Use relative path so install doesn't try to create /etc/ssl (prefix is prepended)
    "--openssldir=etc/ssl"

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
    "--with-zlib-include=${zlib}/include"
    "--with-zlib-lib=${zlib}/lib"
  ];

  # OpenSSL Configure expects CC/AR/RANLIB in environment
  preConfigure = ''
    export CC="${compiler-rt.sysroot}/bin/clang"
    export CXX="${compiler-rt.sysroot}/bin/clang++"
    export AR="${compiler-rt.sysroot}/bin/ar"
    export RANLIB="${compiler-rt.sysroot}/bin/ranlib"
  '';

  enableParallelBuilding = true;

  postInstall = ''
    # Remove self-references from static libraries
    remove-references-to -t $out $out/lib/*.a

    # Remove any generated binaries (shouldn't exist with no-apps)
    rm -rf $out/bin

    # Remove config files and misc directories (not needed for library use)
    rm -rf $out/etc
    rm -rf $out/ssl
  '';

  passthru.sysroot = compiler-rt.sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [
      finalAttrs.finalPackage
      zlib
    ];
  });
})

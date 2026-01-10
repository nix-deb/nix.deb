{
  lib,
  stdenv,
  perl,

  # From scope
  distroName,
  csysroot,
  zlib,
  openssl,
  libssh2,
  nghttp2,
  brotli,
  zstd,
  libidn2,
  libunistring,

  # Injected from nixpkgs
  curl,
}:

# Combined sysroot with all curl dependencies
let
  sysroot = csysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [
      zlib
      openssl
      libssh2
      nghttp2
      brotli
      zstd
      libunistring
      libidn2
    ];
  });
in

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${curl.pname}";
  inherit (curl) version src;

  __structuredAttrs = true;

  nativeBuildInputs = [
    sysroot.make
    perl  # Required for curl's configure script
  ];

  configureFlags = [
    "--host=x86_64-linux-gnu"

    # Static library only
    "--disable-shared"
    "--enable-static"

    # TLS backend (OpenSSL from sysroot)
    "--with-openssl"

    # HTTP/2 support (needed by Nix for better performance)
    "--with-nghttp2"

    # SSH support (needed for git+ssh:// fetches)
    "--with-libssh2"

    # Compression
    "--with-zlib"
    "--with-brotli"
    "--with-zstd"

    # Internationalized domain names
    "--with-libidn2"

    # Disable features not needed by Nix
    "--without-libpsl"  # Public Suffix List for cookies - not needed

    # Enable protocols needed by Nix
    "--enable-http"
    "--enable-ftp"
    "--enable-file"
    "--enable-ipv6"
    "--enable-proxy"
    "--enable-cookies"

    # Disable protocols not needed by Nix
    "--disable-ldap"
    "--disable-ldaps"
    "--disable-rtsp"
    "--disable-dict"
    "--disable-telnet"
    "--disable-tftp"
    "--disable-pop3"
    "--disable-imap"
    "--disable-smb"
    "--disable-smtp"
    "--disable-gopher"
    "--disable-mqtt"

    # Enable AWS SigV4 for S3 binary cache operations
    "--enable-aws"

    # Disable authentication methods not needed
    "--disable-ntlm"
    "--disable-ntlm-wb"

    # Disable misc features not needed
    "--disable-doh"          # DNS-over-HTTPS
    "--disable-websockets"

    # CA certificates - use system CA store at runtime
    "--without-ca-bundle"
    "--without-ca-path"
    "--with-ca-fallback"

    # Use threaded resolver (spawns thread per DNS query using system getaddrinfo).
    # Alternative is c-ares which is truly async but doesn't use system resolver.
    # Threaded is better for <100 connections; c-ares scales to thousands.
    # Nix doesn't need massive concurrency, so threaded + system compat is preferred.
    "--enable-threaded-resolver"
    "--disable-ares"
  ];

  # Only build libcurl, not the curl CLI tool
  # (curl has no --disable-curl flag, so we build only in lib/)
  buildPhase = ''
    runHook preBuild
    make -C lib
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    make -C lib install
    make -C include install
    make install-pkgconfigDATA
    runHook postInstall
  '';
})

{
  lib,
  stdenv,
  perl,

  # From scope
  distroName,
  libssh2,
  nghttp2,

  # Injected from nixpkgs
  curl,
}:

# Combined sysroot with both libssh2 (includes openssl, zlib) and nghttp2
let
  sysroot = libssh2.sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ nghttp2 ];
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

    # Static library only, no CLI tools
    "--disable-shared"
    "--enable-static"
    "--disable-manual"
    "--disable-docs"

    # TLS backend
    "--with-openssl"
    "--without-gnutls"
    "--without-mbedtls"
    "--without-wolfssl"
    "--without-rustls"
    "--without-bearssl"

    # HTTP/2 support (needed by Nix for better performance)
    "--with-nghttp2"
    "--without-ngtcp2"
    "--without-nghttp3"
    "--without-quiche"
    "--without-msh3"

    # SSH support (needed for git+ssh:// fetches)
    "--with-libssh2"
    "--without-libssh"
    "--without-wolfssh"

    # Compression (zlib is in sysroot)
    "--with-zlib"
    "--without-brotli"
    "--without-zstd"

    # Disable features not needed by Nix
    "--without-libpsl"      # Public Suffix List for cookies - not needed
    "--without-libidn2"     # Internationalized domain names - not needed
    "--without-librtmp"     # RTMP streaming - not needed
    "--without-libgsasl"    # SASL authentication - not needed
    "--without-hyper"       # Hyper HTTP backend - not needed

    # Disable protocols not needed by Nix
    # Nix only needs HTTP, HTTPS, and SSH-related protocols
    "--disable-ftp"
    "--disable-file"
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

    # Enable protocols needed by Nix
    "--enable-http"
    "--enable-ipv6"
    "--enable-proxy"
    "--enable-cookies"

    # Enable AWS SigV4 for S3 binary cache operations
    "--enable-aws"

    # Disable authentication methods not needed
    "--disable-ntlm"
    "--disable-ntlm-wb"

    # Disable misc features not needed
    "--disable-doh"          # DNS-over-HTTPS (Nix doesn't use this)
    "--disable-websockets"   # WebSockets - not needed
    "--without-ca-bundle"    # We use system CA store at runtime
    "--without-ca-path"
    "--with-ca-fallback"     # Allow runtime CA discovery

    # Thread safety
    "--enable-threaded-resolver"

    # Disable c-ares (async DNS) - threaded resolver is sufficient
    "--disable-ares"
  ];

  # Remove bin directory if curl installs anything there despite --disable-manual
  postInstall = ''
    rm -rf $out/bin
  '';

  passthru.sysroot = sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ finalAttrs.finalPackage ];
  });
})

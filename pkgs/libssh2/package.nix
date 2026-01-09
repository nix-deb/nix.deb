{
  stdenv,

  # From scope
  distroName,
  openssl,

  # Injected from nixpkgs
  libssh2,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${libssh2.pname}";
  inherit (libssh2) version src;

  nativeBuildInputs = [ openssl.sysroot.make ];

  configureFlags = [
    "--host=x86_64-linux-gnu"
    "--disable-shared"
    "--enable-static"
    "--with-crypto=openssl"
    "--with-libz"
    "--disable-examples-build"
  ];

  passthru.sysroot = openssl.sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ finalAttrs.finalPackage ];
  });
})

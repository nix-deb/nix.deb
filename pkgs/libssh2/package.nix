{
  stdenv,

  # From scope
  distroName,
  csysroot,
  zlib,
  openssl,

  # Injected from nixpkgs
  libssh2,
}:
let
  sysroot = csysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ zlib openssl ];
  });
in
stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${libssh2.pname}";
  inherit (libssh2) version src;

  nativeBuildInputs = [ sysroot.make ];

  configureFlags = [
    "--host=x86_64-linux-gnu"
    "--disable-shared"
    "--enable-static"
    "--with-crypto=openssl"
    "--with-libz"
    "--disable-examples-build"
  ];
})

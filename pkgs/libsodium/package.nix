{
  lib,
  stdenv,

  # From scope
  distroName,
  csysroot,

  # Injected from nixpkgs
  libsodium,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${libsodium.pname}";
  inherit (libsodium) version src;

  nativeBuildInputs = [ csysroot.make ];

  configureFlags = [
    "--host=x86_64-linux-gnu"
    "--disable-shared"
    "--enable-static"
  ];
})

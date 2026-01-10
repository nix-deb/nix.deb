{
  lib,
  stdenv,

  # From scope
  distroName,
  csysroot,

  # Injected from nixpkgs
  libunistring,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${libunistring.pname}";
  inherit (libunistring) version src;

  nativeBuildInputs = [ csysroot.make ];

  configureFlags = [
    "--host=x86_64-linux-gnu"
    "--disable-shared"
    "--enable-static"
  ];
})

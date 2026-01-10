{
  lib,
  stdenv,

  # From scope
  distroName,
  csysroot,

  # Injected from nixpkgs
  attr,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-libattr";
  inherit (attr) version src;

  nativeBuildInputs = [ csysroot.make ];

  configureFlags = [
    "--host=x86_64-linux-gnu"
    "--disable-shared"
    "--enable-static"
  ];

  postInstall = ''
    # Remove binaries - we only need the library
    rm -rf $out/bin
  '';
})

{
  lib,
  stdenv,

  # From scope
  distroName,
  csysroot,

  # Injected from nixpkgs
  xz,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${xz.pname}";
  inherit (xz) version src;

  nativeBuildInputs = [ csysroot.make ];

  configureFlags = [
    "--host=x86_64-linux-gnu"
    "--disable-shared"
    "--enable-static"
    "--disable-xz"
    "--disable-xzdec"
    "--disable-lzmadec"
    "--disable-lzmainfo"
    "--disable-scripts"
    "--disable-doc"
  ];

  # Remove empty bin directory (would conflict with sysroot's bin/)
  postInstall = ''
    rmdir $out/bin
  '';
})

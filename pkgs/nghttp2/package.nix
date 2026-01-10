{
  lib,
  stdenv,

  # From scope
  distroName,
  csysroot,

  # Injected from nixpkgs
  nghttp2,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${nghttp2.pname}";
  inherit (nghttp2) version src;

  nativeBuildInputs = [ csysroot.make ];

  configureFlags = [
    "--host=x86_64-linux-gnu"
    "--disable-shared"
    "--enable-static"
    "--enable-lib-only"  # Disables apps, examples, hpack-tools
  ];

  postInstall = ''
    # Remove empty bin directory to avoid sysroot buildEnv conflicts
    rmdir $out/bin
  '';
})

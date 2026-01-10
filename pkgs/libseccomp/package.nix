{
  lib,
  stdenv,
  gperf,

  # From scope
  distroName,
  csysroot,

  # Injected from nixpkgs
  libseccomp,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${libseccomp.pname}";
  inherit (libseccomp) version src;

  nativeBuildInputs = [
    csysroot.make
    gperf
  ];

  configureFlags = [
    "--host=x86_64-linux-gnu"
    "--disable-shared"
    "--enable-static"
  ];

  postInstall = ''
    # No tools from libseccomp needed,
    rm -rf $out/bin
  '';
})

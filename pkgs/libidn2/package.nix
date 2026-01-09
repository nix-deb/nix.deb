{
  lib,
  stdenv,

  # From scope
  distroName,
  libunistring,

  # Injected from nixpkgs
  libidn2,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-libidn2";

  # Note: libidn2 top-level points to "bin" output; use .out for src/version
  inherit (libidn2.out) version src;

  nativeBuildInputs = [ libunistring.sysroot.make ];

  configureFlags = [
    "--host=x86_64-linux-gnu"
    "--disable-shared"
    "--enable-static"
    "--disable-doc"
    "--disable-gtk-doc"
    "--disable-gtk-doc-html"
    "--disable-nls"  # No locale files
  ];

  postInstall = ''
    rm -rf $out/bin  # idn2 CLI tool - no configure flag to disable
  '';

  passthru.sysroot = libunistring.sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ finalAttrs.finalPackage ];
  });
})

{
  lib,
  stdenv,

  # From scope
  distroName,
  compiler-rt,

  # Injected from nixpkgs
  nghttp2,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${nghttp2.pname}";
  inherit (nghttp2) version src;

  nativeBuildInputs = [ compiler-rt.sysroot.make ];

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

  passthru.sysroot = compiler-rt.sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ finalAttrs.finalPackage ];
  });
})

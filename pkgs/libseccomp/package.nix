{
  lib,
  stdenv,
  gperf,

  # From scope
  distroName,
  compiler-rt,

  # Injected from nixpkgs
  libseccomp,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${libseccomp.pname}";
  inherit (libseccomp) version src;

  nativeBuildInputs = [
    compiler-rt.sysroot.make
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

  passthru.sysroot = compiler-rt.sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ finalAttrs.finalPackage ];
  });
})

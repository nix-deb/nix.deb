{
  lib,
  stdenv,

  # From scope
  distroName,
  compiler-rt,

  # Injected from nixpkgs
  attr,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-libattr";
  inherit (attr) version src;

  nativeBuildInputs = [ compiler-rt.sysroot.make ];

  configureFlags = [
    "--host=x86_64-linux-gnu"
    "--disable-shared"
    "--enable-static"
  ];

  postInstall = ''
    # Remove binaries - we only need the library
    rm -rf $out/bin
  '';

  passthru.sysroot = compiler-rt.sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ finalAttrs.finalPackage ];
  });
})

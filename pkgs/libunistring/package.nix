{
  lib,
  stdenv,

  # From scope
  distroName,
  compiler-rt,

  # Injected from nixpkgs
  libunistring,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${libunistring.pname}";
  inherit (libunistring) version src;

  nativeBuildInputs = [ compiler-rt.sysroot.make ];

  configureFlags = [
    "--host=x86_64-linux-gnu"
    "--disable-shared"
    "--enable-static"
  ];

  passthru.sysroot = compiler-rt.sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ finalAttrs.finalPackage ];
  });
})

{
  lib,
  stdenv,
  autoreconfHook,

  # From scope
  distroName,
  ncurses,

  # Injected from nixpkgs
  editline,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${editline.pname}";
  inherit (editline) version src;

  nativeBuildInputs = [
    autoreconfHook
    ncurses.sysroot.make
  ];

  configureFlags = [
    "--host=x86_64-linux-gnu"
    "--disable-shared"
    "--enable-static"
  ];

  postInstall = ''
    # Remove bin/ to avoid sysroot conflicts
    rm -rf $out/bin
  '';

  passthru.sysroot = ncurses.sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ finalAttrs.finalPackage ];
  });
})

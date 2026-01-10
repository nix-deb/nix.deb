{
  lib,
  stdenv,
  autoreconfHook,

  # From scope
  distroName,
  csysroot,
  ncurses,

  # Injected from nixpkgs
  editline,
}:
let
  sysroot = csysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ ncurses ];
  });
in
stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${editline.pname}";
  inherit (editline) version src;

  nativeBuildInputs = [
    autoreconfHook
    sysroot.make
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
})

{
  lib,
  stdenv,
  buildPackages,

  # From scope
  distroName,
  compiler-rt,

  # Injected from nixpkgs
  ncurses,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${ncurses.pname}";
  inherit (ncurses) version src;

  depsBuildBuild = [ buildPackages.stdenv.cc ];
  nativeBuildInputs = [
    compiler-rt.sysroot.make
    # Need native tic for building terminfo database
    buildPackages.ncurses
  ];

  configureFlags = [
    "--host=x86_64-linux-gnu"
    "--with-build-cc=${buildPackages.stdenv.cc}/bin/cc"
    "--with-tic-path=${buildPackages.ncurses}/bin/tic"
    "--with-infocmp-path=${buildPackages.ncurses}/bin/infocmp"
    "--without-shared"
    "--with-normal"
    "--without-debug"
    "--enable-widec"
    "--without-cxx"
    "--without-cxx-binding"
    "--without-ada"
    "--without-manpages"
    "--without-progs"
    "--without-tests"
    "--enable-termcap"
    "--enable-pc-files"
    "--with-pkg-config-libdir=${placeholder "out"}/lib/pkgconfig"
  ];

  postInstall = ''
    # Remove bin/ to avoid sysroot conflicts
    rm -rf $out/bin

    # Create non-wide symlinks for compatibility
    # Many programs look for -lncurses instead of -lncursesw
    for lib in ncurses form panel menu; do
      ln -sf lib''${lib}w.a $out/lib/lib''${lib}.a
      ln -sf ''${lib}w.pc $out/lib/pkgconfig/''${lib}.pc
    done
    ln -sf libncursesw.a $out/lib/libcurses.a
  '';

  passthru.sysroot = compiler-rt.sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ finalAttrs.finalPackage ];
  });
})

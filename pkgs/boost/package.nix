{
  lib,
  stdenv,
  buildPackages,

  # From scope
  distroName,
  libcxx,
  zlib,
  bzip2,
  xz,
  zstd,

  # Injected from nixpkgs
  boost,
}:

# Boost needs: zlib, bzip2, xz/lzma, zstd for iostreams compression support
# Required components: context, coroutine, iostreams, url, container (+ headers)
let
  sysroot = libcxx.sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ zlib bzip2 xz zstd ];
  });
in

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${boost.pname}";
  inherit (boost) version src;

  __structuredAttrs = true;

  nativeBuildInputs = [
    sysroot
    buildPackages.which  # needed by bootstrap.sh
    buildPackages.gcc    # b2 bootstrap uses gcc to build itself
  ];

  dontUseCmakeConfigure = true;

  # Fix /usr/bin/env shebangs that don't work in Nix sandbox
  postPatch = ''
    patchShebangs tools/build/src/engine/build.sh
  '';

  # Build b2 build tool first
  configurePhase = ''
    runHook preConfigure

    # Bootstrap b2 with gcc (runs on build machine)
    ./bootstrap.sh --with-toolset=gcc --without-icu --prefix=$out

    # Create user-config.jam to configure clang toolset pointing to our sysroot
    cat > user-config.jam <<EOF
    using clang : : "${sysroot}/bin/clang++"
      : <cflags>"--sysroot=${sysroot}"
        <cxxflags>"--sysroot=${sysroot} -stdlib=libc++ -I${sysroot}/include"
        <linkflags>"--sysroot=${sysroot} -stdlib=libc++ -L${sysroot}/lib"
        <archiver>"${sysroot}/bin/ar"
        <ranlib>"${sysroot}/bin/ranlib"
      ;
    EOF

    runHook postConfigure
  '';

  buildPhase = ''
    runHook preBuild

    # Build only the required components
    ./b2 \
      --user-config=user-config.jam \
      --prefix=$out \
      --layout=system \
      toolset=clang \
      variant=release \
      threading=multi \
      link=static \
      runtime-link=static \
      --with-context \
      --with-coroutine \
      --with-iostreams \
      --with-url \
      --with-container \
      --with-headers \
      -sZLIB_INCLUDE="${sysroot}/include" \
      -sZLIB_LIBRARY_PATH="${sysroot}/lib" \
      -sBZIP2_INCLUDE="${sysroot}/include" \
      -sBZIP2_LIBRARY_PATH="${sysroot}/lib" \
      -sLZMA_INCLUDE="${sysroot}/include" \
      -sLZMA_LIBRARY_PATH="${sysroot}/lib" \
      -sZSTD_INCLUDE="${sysroot}/include" \
      -sZSTD_LIBRARY_PATH="${sysroot}/lib" \
      -j$NIX_BUILD_CORES

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    ./b2 \
      --user-config=user-config.jam \
      --prefix=$out \
      --layout=system \
      toolset=clang \
      variant=release \
      threading=multi \
      link=static \
      runtime-link=static \
      --with-context \
      --with-coroutine \
      --with-iostreams \
      --with-url \
      --with-container \
      --with-headers \
      -sZLIB_INCLUDE="${sysroot}/include" \
      -sZLIB_LIBRARY_PATH="${sysroot}/lib" \
      -sBZIP2_INCLUDE="${sysroot}/include" \
      -sBZIP2_LIBRARY_PATH="${sysroot}/lib" \
      -sLZMA_INCLUDE="${sysroot}/include" \
      -sLZMA_LIBRARY_PATH="${sysroot}/lib" \
      -sZSTD_INCLUDE="${sysroot}/include" \
      -sZSTD_LIBRARY_PATH="${sysroot}/lib" \
      install

    runHook postInstall
  '';

  passthru.sysroot = sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ finalAttrs.finalPackage ];
  });
})

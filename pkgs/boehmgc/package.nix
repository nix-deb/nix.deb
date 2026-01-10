{
  lib,
  stdenv,
  autoreconfHook,

  # From scope
  distroName,
  cxxsysroot,

  # Injected from nixpkgs
  boehmgc,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${boehmgc.pname}";
  inherit (boehmgc) version src;

  nativeBuildInputs = [
    cxxsysroot.make
    autoreconfHook
  ];

  # Increase initial mark stack size to prevent stack overflows during parallel GC
  # (required by Nix - see packaging/dependencies.nix)
  env.NIX_CFLAGS_COMPILE = "-DINITIAL_MARK_STACK_SIZE=1048576";

  configureFlags = [
    "--host=x86_64-linux-gnu"
    "--disable-shared"
    "--enable-static"
    # Use pthread support (Nix uses threads)
    "--enable-threads=posix"
    # Enable mmap for better performance
    "--enable-mmap"
    # Use internal atomics (no external libatomic-ops dependency)
    "--with-libatomic-ops=none"
    # Enable large config for large heaps (required by Nix)
    "--enable-large-config"
    # Enable C++ support (needed for gc_cpp.h used by nix-expr)
    "--enable-cplusplus"
  ];

  # Fix undefined macro warnings for _MSVC_LANG
  # The headers use `_MSVC_LANG >= ...` which triggers -Werror=undef on non-MSVC compilers
  # because _MSVC_LANG is only defined on MSVC. Wrap with defined() check.
  postInstall = ''
    substituteInPlace $out/include/gc/gc_config_macros.h $out/include/gc/gc_cpp.h \
      --replace-quiet '_MSVC_LANG >= ' 'defined(_MSVC_LANG) && _MSVC_LANG >= '
  '';
})

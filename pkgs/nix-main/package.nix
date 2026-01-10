{
  lib,
  stdenv,
  buildPackages,

  # From scope
  distroName,
  nix-expr,
}:

let
  nix = buildPackages.nixVersions.nix_2_32;

  # Start from nix-expr.sysroot which already includes:
  # - nix-util, nix-store, nix-fetchers, nix-expr
  # - nlohmann_json, boost, boehmgc, toml11, etc.
  # nix-main only depends on nix-util, nix-store, and nix-expr
  sysroot = nix-expr.sysroot;
in

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-nix-main";
  inherit (nix) version;
  src = nix.src;

  sourceRoot = "${finalAttrs.src.name}/src/libmain";

  nativeBuildInputs = [ sysroot.meson ];

  # Replace the symlink with the actual directory
  postUnpack = ''
    rm $sourceRoot/nix-meson-build-support
    cp -r ${finalAttrs.src}/nix-meson-build-support $sourceRoot/
  '';

  __structuredAttrs = true;

  mesonFlags = [
    "--default-library=static"
    "--cross-file=cross.ini"
  ];

  preConfigure = ''
    # Disable precompiled headers (they require special handling in cross-compilation)
    substituteInPlace nix-meson-build-support/common/meson.build \
      --replace-fail "do_pch = cxx.get_id() == 'clang'" "do_pch = false"

    # Disable prelinking (meson's prelink feature only works with GCC, not clang)
    substituteInPlace meson.build \
      --replace-fail "prelink : true," "prelink : false,"

    # Create a custom meson cross file with -Wno-error=undef for Boehm GC headers
    cat > cross.ini <<EOF
    [binaries]
    c = '${sysroot.meson}/bin/clang'
    cpp = '${sysroot.meson}/bin/clang++'
    ar = '${sysroot.meson}/bin/ar'
    strip = '${sysroot.meson}/bin/strip'
    pkg-config = '${sysroot.meson}/bin/pkg-config'

    [built-in options]
    c_args = ['--sysroot=${sysroot.meson}']
    # -Wno-error=undef is needed because Boehm GC headers check _MSVC_LANG (MSVC-only) which triggers -Werror=undef
    cpp_args = ['--sysroot=${sysroot.meson}', '-stdlib=libc++', '-Wno-error=undef']
    c_link_args = ['--sysroot=${sysroot.meson}']
    cpp_link_args = ['--sysroot=${sysroot.meson}', '-stdlib=libc++']

    [properties]
    pkg_config_libdir = '${sysroot.meson}/lib/pkgconfig'

    [host_machine]
    system = 'linux'
    cpu_family = 'x86_64'
    cpu = 'x86_64'
    endian = 'little'
    EOF
  '';

  postInstall = ''
    # Remove bin/ if it exists to avoid sysroot conflicts
    rm -rf $out/bin
  '';

  passthru.sysroot = sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ finalAttrs.finalPackage ];
  });
})

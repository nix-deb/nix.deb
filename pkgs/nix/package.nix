{
  lib,
  stdenv,
  buildPackages,

  # Injected from nixpkgs (ignored, we use nixVersions.nix_2_32)
  nix,

  # From scope
  distroName,
  nix-cmd,
}:

let
  nixSrc = buildPackages.nixVersions.nix_2_32;

  # nix-cmd.sysroot already includes everything:
  # - nix-util, nix-store, nix-fetchers, nix-expr, nix-flake, nix-main, nix-cmd
  # - All their dependencies (nlohmann_json, boost, boehmgc, toml11, etc.)
  # - lowdown, editline
  sysroot = nix-cmd.sysroot;
in

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-nix";
  inherit (nixSrc) version;
  src = nixSrc.src;

  sourceRoot = "${finalAttrs.src.name}/src/nix";

  nativeBuildInputs = [ sysroot.meson ];

  # Replace symlinks with actual directories
  postUnpack = ''
    rm $sourceRoot/nix-meson-build-support
    cp -r ${finalAttrs.src}/nix-meson-build-support $sourceRoot/

    rm $sourceRoot/doc
    cp -r ${finalAttrs.src}/doc $sourceRoot/

    rm $sourceRoot/scripts
    cp -r ${finalAttrs.src}/scripts $sourceRoot/

    rm $sourceRoot/misc
    cp -r ${finalAttrs.src}/misc $sourceRoot/
  '';

  __structuredAttrs = true;

  mesonFlags = [
    "--cross-file=cross.ini"
  ];

  preConfigure = ''
    # Disable precompiled headers (they require special handling in cross-compilation)
    substituteInPlace nix-meson-build-support/common/meson.build \
      --replace-fail "do_pch = cxx.get_id() == 'clang'" "do_pch = false"

    # Create a custom meson cross file
    # Note: cpp_link_args includes static library deps that aren't picked up by pkg-config
    # when linking the final executable (libarchive deps: -lacl -lattr -llzma -lbz2)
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
    # Static library deps that pkg-config doesn't pick up for executables:
    # - libarchive deps: -lacl -lattr -llzma -lbz2
    # - libgit2 deps: -lpcre2-8
    cpp_link_args = ['--sysroot=${sysroot.meson}', '-stdlib=libc++', '-lacl', '-lattr', '-llzma', '-lbz2', '-lpcre2-8']

    [properties]
    pkg_config_libdir = '${sysroot.meson}/lib/pkgconfig'

    [host_machine]
    system = 'linux'
    cpu_family = 'x86_64'
    cpu = 'x86_64'
    endian = 'little'
    EOF
  '';
})

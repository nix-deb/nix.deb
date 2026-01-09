{
  lib,
  stdenvNoCC,
  newScope,
  llvmPackages_latest,

  # Nixpkgs packages (for sources)
  pkgs,

  # Provided from ./default.nix
  distroName,
  distroVersion,
}:
let
  inherit (lib) importJSON makeScope;
  scope = makeScope newScope (
    self:
    let
      inherit (self) callPackage;
    in
    {
      # The distro name and version are always accessible in this scope
      inherit distroName distroVersion;

      # We never want to use the built-in compiler tools
      stdenv = stdenvNoCC;

      # Derivation constructor for a sysroot environment
      sysroot = callPackage ./sysroot.nix {
        inherit (llvmPackages_latest) clang-unwrapped bintools-unwrapped;
      };

      # The root, from the distro's packages repository
      glibc = callPackage ./glibc.nix { };

      # Toolchain stages
      compiler-rt = callPackage ./compiler-rt.nix {
        inherit (llvmPackages_latest) clang-unwrapped compiler-rt llvm;
      };

      libcxx = callPackage ./libcxx.nix {
        inherit (llvmPackages_latest) libcxx libunwind;
      };

      # Tier 1 libraries
      libblake3 = callPackage ./libblake3.nix {
        inherit (pkgs) libblake3;
      };

      zlib = callPackage ./zlib.nix {
        inherit (pkgs) zlib;
      };

      bzip2 = callPackage ./bzip2.nix {
        inherit (pkgs) bzip2;
      };

      xz = callPackage ./xz.nix {
        inherit (pkgs) xz;
      };

      zstd = callPackage ./zstd.nix {
        inherit (pkgs) zstd;
      };

      brotli = callPackage ./brotli.nix {
        inherit (pkgs) brotli;
      };

      libsodium = callPackage ./libsodium.nix {
        inherit (pkgs) libsodium;
      };

      libcpuid = callPackage ./libcpuid.nix {
        inherit (pkgs) libcpuid;
      };

      libseccomp = callPackage ./libseccomp.nix {
        inherit (pkgs) libseccomp;
      };
    }
  );
in
scope

{
  nixpkgs,
  systems,
  self,
}:
let
  inherit (nixpkgs.lib)
    attrNames
    concatMap
    hasSuffix
    importJSON
    listToAttrs
    makeScope
    mapAttrs
    removeSuffix
    getVersion
    versions
    ;
  distros = importJSON ../distros.json;
in
{
  packages = listToAttrs (
    map (
      system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
        inherit (pkgs) stdenvNoCC newScope llvmPackages_latest;
        clangMajor = versions.major (getVersion llvmPackages_latest.clang-unwrapped);
        distroScope =
          self:
          let
            # These are the base items in the scope and are specially constructed.
            base = {
              # We never want to use the built-in compiler tools
              stdenv = stdenvNoCC;

              # Derivation constructor for a sysroot environment
              mkSysroot = self.callPackage ../pkgs/sysroot/package.nix {
                inherit (llvmPackages_latest) clang-unwrapped bintools-unwrapped;
              };

              # The root, from the distro's packages repository
              glibc = self.callPackage ../pkgs/glibc/package.nix { };

              # Toolchain stages
              compiler-rt = self.callPackage ../pkgs/compiler-rt/package.nix {
                inherit (llvmPackages_latest) clang-unwrapped compiler-rt llvm;
              };

              libcxx = self.callPackage ../pkgs/libcxx/package.nix {
                inherit (llvmPackages_latest) libcxx libunwind;
              };

              # Base sysroots for building packages
              # glibc.sysroot - minimal C sysroot without compiler-rt
              # compiler-rt.sysroot - C sysroot with compiler-rt (for C libraries)
              # libcxx.sysroot - C++ sysroot with libc++ (for C++ libraries)
              sysroot = self.mkSysroot.override {
                paths = [ self.glibc ];
              };

              csysroot = self.mkSysroot.override {
                flags = {
                  "--rtlib" = "compiler-rt";
                  "-resource-dir" = "$out/lib/clang/${clangMajor}";
                };
                paths = [
                  self.glibc
                  llvmPackages_latest.clang-unwrapped.lib
                  self.compiler-rt
                ];
              };

              cxxsysroot = self.mkSysroot.override {
                flags = {
                  "--rtlib" = "compiler-rt";
                  "-resource-dir" = "$out/lib/clang/${clangMajor}";
                  "--unwindlib" = "libunwind";
                  "-stdlib" = "libc++";
                  "-cxx-isystem$out/include/c++/v1" = null;
                };
                paths = [
                  self.glibc
                  llvmPackages_latest.clang-unwrapped.lib
                  self.compiler-rt
                  self.libcxx
                ];
              };
            };

            # Everything else has a standard definition.
            listing = builtins.readDir ../pkgs;
            rest = concatMap (
              name:
              let
                # Only inject from nixpkgs if the attribute exists
                nixpkgsInjection =
                  if pkgs ? ${name} then { ${name} = pkgs.${name}; } else { };
                result = {
                  inherit name;
                  value = self.callPackage ../pkgs/${name}/package.nix nixpkgsInjection;
                };
              in
              if listing.${name} == "directory" && !(base ? ${name}) then [ result ] else [ ]
            ) (attrNames listing);
          in
          base // listToAttrs rest;
      in
      {
        name = system;
        value = mapAttrs (
          distroName: distroVersion:
          makeScope newScope (
            # The distro name and version are always accessible in this scope
            self: distroScope self // { inherit distroName distroVersion; }
          )
        ) distros;
      }
    ) (import systems)
  );
}

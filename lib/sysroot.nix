let
  f =
    {
      lib,
      buildEnv,
      buildPackages,

      # From scope
      distroName,
      distroVersion,

      # Directly injected
      clang-unwrapped,
      bintools-unwrapped,

      # Intended to be overridden
      paths ? [ ],
      flags ? { },
      ...
    }@args:

    let
      inherit (lib)
        attrNames
        concatStringsSep
        functionArgs
        mapAttrsToList
        ;

      inherit (buildPackages) cmakeMinimal ninja runtimeShell;

      defaultArgs = {
        name = "${distroName}-sysroot-${distroVersion}";
        pname = "${distroName}-sysroot";
        version = distroVersion;
        paths = paths;
      };

      flagsStr = concatStringsSep "\n" (
        mapAttrsToList (name: value: if value == null then name else "${name}=${value}") flags
      );

      buildSysroot = ''
        # Create clang config file
        cat > $out/clang.cfg <<EOF
        --sysroot=$out
        -fuse-ld=lld
        ${flagsStr}
        -B$out/bin
        EOF

        # Create clang wrappers
        mkdir -p $out/bin
        for tool in clang clang++ clang-cpp; do
          cat > $out/bin/$tool <<EOF
        #!${runtimeShell}
        exec ${lib.getExe' clang-unwrapped "$tool"} --config=$out/clang.cfg "\$@"
        EOF
          chmod +x $out/bin/$tool
        done

        # Symlink bintools
        for tool in ar nm objcopy objdump ranlib readelf size strings strip ld ld.lld; do
          ln -s ${lib.getExe' bintools-unwrapped "$tool"} $out/bin/$tool
        done
      '';

      # remove the named arguments; everything else passes through to buildEnv
      remainingArgs = removeAttrs args (attrNames (functionArgs f));
      buildEnvArgs =
        defaultArgs
        // remainingArgs
        // {
          postBuild = buildSysroot;

          passthru.make = result.override {
            postBuild = buildSysroot + ''
              mkdir -p $out/nix-support
              cat > $out/nix-support/setup-hook <<EOF
              export CC=$out/bin/clang
              export CXX=$out/bin/clang++
              export AR=$out/bin/ar
              export RANLIB=$out/bin/ranlib
              export NM=$out/bin/nm
              export STRIP=$out/bin/strip
              export READELF=$out/bin/readelf
              EOF
            '';
          };

          passthru.cmake = result.override {
            postBuild = buildSysroot + ''
              # Symlink ninja
              ln -s ${lib.getExe ninja} $out/bin/ninja

              # Wrap cmake to find build tools in this sysroot
              cat > $out/toolchain.cmake <<EOF
              set(CMAKE_C_COMPILER $out/bin/clang)
              set(CMAKE_CXX_COMPILER $out/bin/clang++)
              set(CMAKE_AR $out/bin/ar)
              set(CMAKE_RANLIB $out/bin/ranlib)
              set(CMAKE_LINKER $out/bin/ld)
              set(CMAKE_NM $out/bin/nm)
              set(CMAKE_OBJCOPY $out/bin/objcopy)
              set(CMAKE_STRIP $out/bin/strip)
              set(CMAKE_READELF $out/bin/readelf)

              set(CMAKE_EXPORT_NO_PACKAGE_REGISTRY ON)
              set(CMAKE_FIND_USE_PACKAGE_REGISTRY OFF)
              set(CMAKE_FIND_USE_SYSTEM_PACKAGE_REGISTRY OFF)
              EOF

              cat > $out/bin/cmake <<EOF
              exec ${lib.getExe cmakeMinimal} -DCMAKE_TOOLCHAIN_FILE=$out/toolchain.cmake "\$@"
              EOF
              chmod +x $out/bin/cmake

              # Use the setup hooks, dropping the toolchain lines
              grep -oe 'CMAKE\w\+' $out/toolchain.cmake > exclude.lst
              mkdir $out/nix-support
              grep -hvFf exclude.lst \
                ${cmakeMinimal}/nix-support/setup-hook \
                ${ninja}/nix-support/setup-hook > \
                $out/nix-support/setup-hook
            '';
          };
        };
      result = buildEnv buildEnvArgs;
    in
    result;
in
f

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

      inherit (buildPackages) cmakeMinimal meson ninja pkg-config-unwrapped runtimeShell;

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

          passthru.meson =
            let
              mesonExe = lib.getExe meson;
            in
            result.override {
              postBuild = buildSysroot + ''
                # Symlink ninja
                ln -s ${lib.getExe ninja} $out/bin/ninja

                # Create pkg-config wrapper that sets the correct search path
                # and always uses --static to pick up Libs.private and Requires.private
                cat > $out/bin/pkg-config <<PKGCONFIG
                #!${runtimeShell}
                export PKG_CONFIG_LIBDIR="$out/lib/pkgconfig"
                export PKG_CONFIG_PATH=""
                exec ${lib.getExe pkg-config-unwrapped} --static "\$@"
                PKGCONFIG
                chmod +x $out/bin/pkg-config

                # Symlink cmake (needed for meson's cmake dependency method, e.g., toml11)
                ln -s ${lib.getExe cmakeMinimal} $out/bin/cmake

                # Create meson cross file
                cat > $out/meson-cross.ini <<EOF
                [binaries]
                c = '$out/bin/clang'
                cpp = '$out/bin/clang++'
                ar = '$out/bin/ar'
                strip = '$out/bin/strip'
                pkg-config = '$out/bin/pkg-config'
                cmake = '$out/bin/cmake'

                [built-in options]
                c_args = ['--sysroot=$out']
                # -Wno-error=undef is needed because Boehm GC headers check _MSVC_LANG (MSVC-only) which triggers -Werror=undef
                cpp_args = ['--sysroot=$out', '-stdlib=libc++', '-Wno-error=undef']
                c_link_args = ['--sysroot=$out']
                cpp_link_args = ['--sysroot=$out', '-stdlib=libc++']

                [properties]
                pkg_config_libdir = '$out/lib/pkgconfig'
                cmake_prefix_path = '$out/lib/cmake'

                [host_machine]
                system = 'linux'
                cpu_family = 'x86_64'
                cpu = 'x86_64'
                endian = 'little'
                EOF

                # Setup hook for meson
                mkdir -p $out/nix-support
                cat > $out/nix-support/setup-hook <<EOF
                export PKG_CONFIG_PATH=$out/lib/pkgconfig
                mesonConfigurePhase() {
                    runHook preConfigure
                    ${mesonExe} setup build \\
                        --cross-file=$out/meson-cross.ini \\
                        --prefix=\$out \\
                        "\''${mesonFlags[@]}"
                    cd build
                    runHook postConfigure
                }
                configurePhase=mesonConfigurePhase

                mesonBuildPhase() {
                    runHook preBuild
                    ${mesonExe} compile -j\''${NIX_BUILD_CORES:-1}
                    runHook postBuild
                }
                buildPhase=mesonBuildPhase

                mesonInstallPhase() {
                    runHook preInstall
                    ${mesonExe} install --no-rebuild
                    runHook postInstall
                }
                installPhase=mesonInstallPhase
                EOF
              '';
            };
        };
      result = buildEnv buildEnvArgs;
    in
    result;
in
f

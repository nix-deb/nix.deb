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

      defaultArgs = rec {
        name = "${pname}-${version}";
        pname = "${distroName}-sysroot";
        version = distroVersion;
        inherit paths;
      };

      flagsStr = concatStringsSep "\n" (
        mapAttrsToList (name: value: if value == null then name else "${name}=${value}") flags
      );

      # remove the named arguments; everything else passes through to buildEnv
      remainingArgs = removeAttrs args (attrNames (functionArgs f));
      buildEnvArgs =
        defaultArgs
        // remainingArgs
        // {
          postBuild = ''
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
              cat > $out/bin/$tool <<WRAPPER
            #!${buildPackages.runtimeShell}
            exec ${lib.getExe' clang-unwrapped "$tool"} --config=$out/clang.cfg "\$@"
            WRAPPER
              chmod +x $out/bin/$tool
            done

            # Symlink bintools
            for tool in ar nm objcopy objdump ranlib readelf size strings strip ld ld.lld; do
              ln -s ${lib.getExe' bintools-unwrapped "$tool"} $out/bin/$tool
            done
          '';
        };
    in
    buildEnv buildEnvArgs;
in
f

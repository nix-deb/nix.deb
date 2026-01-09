{
  lib,
  stdenv,
  python3,
  buildEnv,

  # From scope
  distroName,
  glibc,

  # Directly injected
  clang-unwrapped,
  compiler-rt,
  llvm,
}:
let
  clangMajor = lib.versions.major (lib.getVersion clang-unwrapped);
in
stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${compiler-rt.pname}";
  inherit (compiler-rt) version src;

  sourceRoot = "${finalAttrs.src.name}/compiler-rt";

  nativeBuildInputs = [
    glibc.sysroot.cmake
    python3
  ];

  cmakeFlags = [
    # Skip linker tests - we're building compiler-rt to enable linking!
    (lib.cmakeFeature "CMAKE_TRY_COMPILE_TARGET_TYPE" "STATIC_LIBRARY")

    # Only build builtins (crtbegin, crtend, libclang_rt.builtins)
    (lib.cmakeBool "COMPILER_RT_BUILD_BUILTINS" true)
    (lib.cmakeBool "COMPILER_RT_BUILD_CRT" true)
    (lib.cmakeBool "COMPILER_RT_BUILD_SANITIZERS" false)
    (lib.cmakeBool "COMPILER_RT_BUILD_XRAY" false)
    (lib.cmakeBool "COMPILER_RT_BUILD_LIBFUZZER" false)
    (lib.cmakeBool "COMPILER_RT_BUILD_PROFILE" false)
    (lib.cmakeBool "COMPILER_RT_BUILD_CTX_PROFILE" false)
    (lib.cmakeBool "COMPILER_RT_BUILD_MEMPROF" false)
    (lib.cmakeBool "COMPILER_RT_BUILD_ORC" false)
    (lib.cmakeBool "COMPILER_RT_BUILD_GWP_ASAN" false)

    # Standalone build - provide LLVM cmake modules
    (lib.cmakeBool "COMPILER_RT_STANDALONE_BUILD" true)
    (lib.cmakeBool "COMPILER_RT_INCLUDE_TESTS" false)
    (lib.cmakeFeature "LLVM_CMAKE_DIR" "${llvm.src}/llvm/cmake/modules")
    (lib.cmakeFeature "LLVM_MAIN_SRC_DIR" "${llvm.src}/llvm")

    # Install to clang resource dir layout with per-target directories
    (lib.cmakeFeature "COMPILER_RT_INSTALL_PATH" "lib/clang/${clangMajor}")
    (lib.cmakeBool "LLVM_ENABLE_PER_TARGET_RUNTIME_DIR" true)
  ];

  passthru.sysroot = glibc.sysroot.override (prev: {
    flags = (prev.flags or { }) // {
      "--rtlib" = "compiler-rt";
      "-resource-dir" = "$out/lib/clang/${clangMajor}";
    };
    paths = (prev.paths or [ ]) ++ [
      clang-unwrapped.lib
      finalAttrs.finalPackage
    ];
  });
})

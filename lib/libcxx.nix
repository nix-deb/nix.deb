{
  lib,
  stdenv,
  cmake,
  ninja,
  python3,
  buildEnv,

  # From scope
  compiler-rt,
  clang,
  bintools,
  distroName,

  # Directly injected
  libcxx,
  libunwind,
}:
stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${libcxx.pname}";
  inherit (libcxx) version;

  # We need to build libunwind, libc++abi, and libc++ together, so wire those sources up.
  src = buildEnv {
    name = "${finalAttrs.pname}-source";
    paths = [
      libcxx.src
      libunwind.src
    ];
  };

  sourceRoot = "${finalAttrs.src.name}/runtimes";

  nativeBuildInputs = [
    cmake
    ninja
    python3
    compiler-rt.sysroot
  ];

  cmakeFlags = [
    # Skip CXX linker test - we're building libc++ itself
    (lib.cmakeFeature "CMAKE_TRY_COMPILE_TARGET_TYPE" "STATIC_LIBRARY")

    # Build all three runtimes together
    (lib.cmakeFeature "LLVM_ENABLE_RUNTIMES" "libunwind;libcxxabi;libcxx")
    (lib.cmakeBool "LLVM_INCLUDE_TESTS" false)
    (lib.cmakeBool "LLVM_INCLUDE_DOCS" false)

    # libunwind options
    (lib.cmakeBool "LIBUNWIND_INCLUDE_TESTS" false)
    (lib.cmakeBool "LIBUNWIND_INCLUDE_DOCS" false)
    (lib.cmakeBool "LIBUNWIND_USE_COMPILER_RT" true)
    (lib.cmakeBool "LIBUNWIND_ENABLE_STATIC" true)
    (lib.cmakeBool "LIBUNWIND_ENABLE_SHARED" false)

    # libcxxabi options
    (lib.cmakeBool "LIBCXXABI_INCLUDE_TESTS" false)
    (lib.cmakeBool "LIBCXXABI_USE_COMPILER_RT" true)
    (lib.cmakeBool "LIBCXXABI_USE_LLVM_UNWINDER" true)
    (lib.cmakeBool "LIBCXXABI_ENABLE_STATIC" true)
    (lib.cmakeBool "LIBCXXABI_ENABLE_SHARED" false)
    (lib.cmakeBool "LIBCXXABI_STATICALLY_LINK_UNWINDER_IN_STATIC_LIBRARY" true)

    # libcxx options
    (lib.cmakeBool "LIBCXX_INCLUDE_TESTS" false)
    (lib.cmakeBool "LIBCXX_INCLUDE_BENCHMARKS" false)
    (lib.cmakeBool "LIBCXX_USE_COMPILER_RT" true)
    (lib.cmakeFeature "LIBCXX_CXX_ABI" "libcxxabi")
    (lib.cmakeBool "LIBCXX_ENABLE_STATIC" true)
    (lib.cmakeBool "LIBCXX_ENABLE_SHARED" false)
    (lib.cmakeBool "LIBCXX_STATICALLY_LINK_ABI_IN_STATIC_LIBRARY" true)
    (lib.cmakeBool "LIBCXX_HAS_ATOMIC_LIB" false)
  ];

  passthru.sysroot = compiler-rt.sysroot.override (prev: {
    flags = (prev.flags or { }) // {
      "--unwindlib" = "libunwind";
      "-stdlib" = "libc++";
      "-cxx-isystem$out/include/c++/v1" = null;
    };
    paths = (prev.paths or [ ]) ++ [ finalAttrs.finalPackage ];
  });

})

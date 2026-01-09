# CLAUDE.md - Agent Tips for nix.deb

## Project Overview

This project builds a pure LLVM toolchain targeting Ubuntu/Debian glibc, producing `.deb` packages of Nix. The toolchain stages are:

1. **glibc** - Extract Ubuntu .deb packages (libc6, libc6-dev, linux-libc-dev), fix absolute symlinks to relative
2. **compiler-rt** - Build LLVM builtins/CRT objects, add clang builtin headers from `clang-unwrapped.lib`
3. **libcxx** - Build libunwind + libcxxabi + libc++ together via `LLVM_ENABLE_RUNTIMES`

Each stage produces a `passthru.sysroot` that layers on the previous stage via `buildEnv`. The sysroot includes a clang wrapper with `clang.cfg` containing accumulated flags.

## Architecture

### Sysroot Layering

```
glibc.sysroot        → base clang wrapper + glibc from .deb packages
compiler-rt.sysroot  → adds --rtlib=compiler-rt, -resource-dir, clang headers
libcxx.sysroot       → adds -stdlib=libc++, --unwindlib=libunwind, -cxx-isystem
```

Each layer calls `prev.sysroot.override` to add flags and paths. The `buildEnv` merges all paths into a single output with symlinks.

### Key Files

- `lib/sysroot.nix` - Creates clang wrapper with `clang.cfg`, cmake toolchain file
- `lib/glibc.nix` - Extracts .deb packages, fixes symlinks
- `lib/compiler-rt.nix` - Builds builtins/CRT, sets `-resource-dir`
- `lib/libcxx.nix` - Builds libc++ stack with `LLVM_ENABLE_RUNTIMES`
- `lib/package.nix` - Creates the scope with all packages for a distro

## Critical Knowledge

## Build Commands

```bash
# Build toolchain stages
nix build -L .#focal.glibc
nix build -L .#focal.compiler-rt
nix build -L .#focal.libcxx

# Build libraries (use libcxx.sysroot as the toolchain)
nix build -L .#focal.libblake3

# Get a sysroot with all built libraries
nix build .#focal.libblake3.sysroot
```

## Testing

```bash
# Test compilation with a sysroot
nix build .#focal.libcxx.sysroot
./result/bin/clang -o /tmp/test /tmp/test.c
./result/bin/clang++ -o /tmp/test /tmp/test.cpp

# Verify the binary targets the right glibc
ldd /tmp/test  # Will fail on NixOS - binaries target Ubuntu glibc
file /tmp/test
```

## Common Patterns

### Adding a New Library

**C libraries** use `compiler-rt.sysroot` (no C++ runtime needed):

```nix
# lib/zlib.nix
{ lib, stdenv, compiler-rt, distroName, zlib }:
stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${zlib.pname}";
  inherit (zlib) version src;

  nativeBuildInputs = [ compiler-rt.sysroot ];

  passthru.sysroot = compiler-rt.sysroot.override (prev: {
    paths = (prev.paths or []) ++ [ finalAttrs.finalPackage ];
  });
})
```

**C++ libraries** use `libcxx.sysroot`:

```nix
# lib/boost.nix
{ lib, stdenv, libcxx, distroName, boost }:
stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${boost.pname}";
  inherit (boost) version src;

  nativeBuildInputs = [ libcxx.sysroot ];

  passthru.sysroot = libcxx.sysroot.override (prev: {
    paths = (prev.paths or []) ++ [ finalAttrs.finalPackage ];
  });
})
```

This keeps C library chains lightweight. C++ libraries can depend on C library sysroots since `libcxx.sysroot` inherits from `compiler-rt.sysroot`.

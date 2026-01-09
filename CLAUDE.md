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

- `lib/default.nix` - Creates distro scopes, auto-discovers packages in `pkgs/`
- `pkgs/sysroot/package.nix` - Creates clang wrapper with `clang.cfg`, cmake toolchain file
- `pkgs/glibc/package.nix` - Extracts .deb packages, fixes symlinks
- `pkgs/compiler-rt/package.nix` - Builds builtins/CRT, sets `-resource-dir`
- `pkgs/libcxx/package.nix` - Builds libc++ stack with `LLVM_ENABLE_RUNTIMES`

### Adding New Packages

Packages are auto-discovered from `pkgs/*/package.nix`. To add a new package:

1. Create `pkgs/<name>/package.nix`
2. The package is automatically available as `.#focal.<name>`

No need to edit any central file. The nixpkgs source package is injected as `{ <name> }` in the function arguments.

## Critical Knowledge

### Nix Build Basics

- Builds are sandboxed with no network access
- `$out` is the only writable output path
- After install phase, `$out` becomes read-only
- Use `postInstall` for cleanup after installation completes
- CMake flags: use `lib.cmakeBool "FLAG" true/false` helper

### Debugging Builds

```bash
# Build with verbose output
nix build -L .#focal.libfoo

# Enter build environment to debug
nix develop .#focal.libfoo

# Check what's in a build output
nix build .#focal.libfoo && ls -la result/
```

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

### Sysroot bin/ Conflicts

Check if there's something in ./result/bin.
The sysroot's `bin/` directory contains clang/llvm tool wrappers.
If a library installs executables to `bin/`, the sysroot's `buildEnv` may fail when merging paths.
Solutions:

1. **Preferred**: Disable building tools via configure flags (e.g., `--disable-programs`, `-DBUILD_TOOLS=OFF`)
2. **Fallback**: Remove `bin/` in postInstall: `postInstall = ''rm -rf $out/bin'';`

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

### Sysroot Variants

Each sysroot has variants for different build systems:
- `.cmake` - Adds cmake wrapper, ninja, toolchain.cmake
- `.make` - Exports CC/CXX/AR/RANLIB/etc via setup-hook

### CMake Projects

```nix
nativeBuildInputs = [ compiler-rt.sysroot.cmake ];
# cmake just works - toolchain.cmake is auto-loaded
```

### Autotools Projects

```nix
nativeBuildInputs = [ compiler-rt.sysroot.make ];
configureFlags = [ "--host=x86_64-linux-gnu" ... ];
# CC/AR/RANLIB picked up from environment
```

### Passing CFLAGS to Autotools

When you need to pass CFLAGS with spaces (e.g., multiple `-D` defines), use `__structuredAttrs`:

```nix
__structuredAttrs = true;
nativeBuildInputs = [ compiler-rt.sysroot.make ];

configureFlags = [
  "--host=x86_64-linux-gnu"
  # With __structuredAttrs, this is a single array element (spaces preserved)
  ("CFLAGS=" + lib.concatStringsSep " " [
    "-DFOO_ENABLE_FEATURE"
    "-DFOO_MAX_SIZE=1000"
  ])
];
```

**Why `__structuredAttrs`?** Without it, `configureFlags` is interpolated into a shell string and word-split, so `"CFLAGS=-DA -DB"` becomes two arguments. With `__structuredAttrs`, it's a proper bash array where each element stays intact.

**Alternatives (less preferred):**
- `env.CFLAGS = "-DA -DB";` — works but separates CFLAGS from configureFlags
- `NIX_CFLAGS_COMPILE` — heavy-handed, injects into every compiler call via wrapper

### Makefile Projects (hardcoded CC)

Some Makefiles hardcode `CC=gcc`. Use `__structuredAttrs` with `makeFlagsArray`:

```nix
__structuredAttrs = true;
nativeBuildInputs = [ compiler-rt.sysroot ];

makeFlagsArray = [
  "CC=${compiler-rt.sysroot}/bin/clang"
  "AR=${compiler-rt.sysroot}/bin/ar"
  "CFLAGS=-O2 -D_FILE_OFFSET_BITS=64"  # spaces preserved
];
```

### C vs C++ Libraries

- **C libraries** → `compiler-rt.sysroot` (lighter, no C++ runtime)
- **C++ libraries** → `libcxx.sysroot` (includes libc++)

# nix.deb Build TODO

Dependencies for building Nix with a pure LLVM toolchain targeting Ubuntu/Debian glibc.

## Progress

### Toolchain (Complete)
- [x] glibc - Ubuntu libc from .deb packages
- [x] compiler-rt - LLVM builtins and CRT objects
- [x] libcxx - libc++, libc++abi, libunwind

### Tier 1: Core C Libraries
- [x] libattr - Extended attributes (dependency of libacl)
- [x] libacl - POSIX ACLs (needed for libarchive ACL support)
- [x] libblake3 - BLAKE3 hash
- [x] zlib - Compression
- [x] bzip2 - Compression
- [x] xz (liblzma) - LZMA compression
- [x] zstd - Zstandard compression
- [x] brotli - Brotli compression
- [x] libsodium - Cryptography
- [x] libcpuid - CPU feature detection
- [x] libseccomp - Syscall filtering
- [x] pcre2 - Regex
- [x] libunistring - Unicode
- [x] nghttp2 - HTTP/2
- [x] ncurses - Terminal handling (dependency of editline)

### Tier 2: With Simple Dependencies
- [x] openssl (zlib)
- [x] sqlite (zlib)
- [ ] libxml2 (zlib, xz)
- [x] libidn2 (libunistring)

### Tier 3: Network
- [x] libssh2 (openssl, zlib)
- [ ] libpsl (libunistring, libidn2)
- [x] curl (openssl, nghttp2, zlib, zstd, brotli, libssh2, libidn2, libpsl)

### Tier 4: Higher-Level
- [x] libgit2 (openssl, libssh2, zlib, pcre2)
- [x] libarchive (zlib, bzip2, xz, zstd, openssl)
- [x] boehm-gc
- [x] editline (ncurses)
- [x] lowdown

### Tier 5: C++
- [x] boost (zlib, bzip2, xz, zstd) - needs: context, coroutine, iostreams, url, container
- [x] nlohmann_json (header-only)
- [x] toml11 (header-only)

### Tier 6: AWS SDK (Optional - SKIP RECOMMENDED)

**Status**: S3 support is completely optional. Nix builds and runs fine without it.

**What AWS enables**: S3 binary cache store (`s3://bucket-name` URIs). Without AWS SDK:
- `nix copy --to s3://...` fails with "Nix is not built with S3 support"
- All other functionality works normally (HTTP binary caches, local stores, SSH stores, etc.)
- Public S3 caches can still be accessed via HTTPS URLs (e.g., `https://bucket.s3.amazonaws.com`)

**Build system detection**: Meson uses `dependency('aws-cpp-sdk-s3', required : false)`. If not found, `NIX_WITH_S3_SUPPORT=0` is set and S3 code is compiled out via `#if NIX_WITH_S3_SUPPORT`.

**Dependency tree (14 packages, all cmake)**:
```
aws-sdk-cpp (C++)
└── aws-crt-cpp (C++)
    ├── aws-c-s3
    │   ├── aws-c-auth
    │   │   ├── aws-c-sdkutils ─── aws-c-common
    │   │   ├── aws-c-http
    │   │   │   ├── aws-c-compression ─── aws-c-common
    │   │   │   ├── aws-c-io
    │   │   │   │   ├── aws-c-cal ─── aws-c-common, openssl
    │   │   │   │   └── s2n-tls ─── openssl
    │   │   │   └── aws-c-cal
    │   │   └── aws-c-cal
    │   ├── aws-checksums ─── aws-c-common
    │   └── aws-c-http
    ├── aws-c-mqtt ─── aws-c-http, aws-c-io
    ├── aws-c-event-stream ─── aws-c-io, aws-checksums
    └── (all the above transitively)
```

**AWS SDK libraries linked by Nix** (from meson.build):
- aws-cpp-sdk-transfer (multi-part uploads)
- aws-cpp-sdk-s3 (S3 operations)
- aws-cpp-sdk-identity-management (IAM role assumption)
- aws-cpp-sdk-cognito-identity (Cognito auth)
- aws-cpp-sdk-sts (STS token service)
- aws-cpp-sdk-core (base SDK)
- aws-crt-cpp (C++ wrapper for C libs)

**Recommendation**: SKIP for initial release. Reasons:
1. 14 additional packages to build and maintain
2. aws-sdk-cpp is notoriously slow to compile (marked "big-parallel" in nixpkgs)
3. Feature is optional - most users use HTTPS binary caches anyway
4. Can be added later as an enhancement

### Tier 7: Nix
- [ ] nix-util
- [ ] nix-store
- [ ] nix-fetchers
- [ ] nix-expr
- [ ] nix-flake
- [ ] nix-main
- [ ] nix-cmd
- [ ] nix

## Version Requirements (from Nix meson.build)

- boost >= 1.87.0
- nlohmann_json >= 3.9
- sqlite >= 3.6.19
- libgit2 >= 1.9
- libeditline >= 1.14
- lowdown >= 0.9.0
- toml11 >= 4.0.0

## Build Systems

**Which sysroot to use:**
- C libraries → `compiler-rt.sysroot`
- C++ libraries → `libcxx.sysroot`

| Type | Sysroot Variant | Notes |
|------|-----------------|-------|
| cmake | `.cmake` | Toolchain auto-loaded |
| autotools | `.make` | Add `--host=x86_64-linux-gnu` |
| make (env) | `.make` | CC/AR/RANLIB from env |
| make (hardcoded) | base + `makeFlagsArray` | Use `__structuredAttrs = true` |
| meson | TBD | Cross-file needed |
| boost b2 | `libcxx.sysroot` | Custom user-config.jam with clang toolset |
| header-only | base | Just copy headers |

## Known Issues

- Binaries only run on matching glibc version (e.g., Ubuntu Focal = glibc 2.31)

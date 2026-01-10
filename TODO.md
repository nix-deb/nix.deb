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

### Tier 6: AWS SDK (Optional - enables S3 binary caches)

All cmake. Enables `s3://` URIs for `nix copy`. Without it, Nix works fine (use HTTPS URLs for S3 caches).

**C libraries** (use compiler-rt.sysroot):
- [x] aws-c-common - Base library (no deps)
- [x] aws-checksums - CRC32c/CRC32 (aws-c-common)
- [x] aws-c-cal - Crypto abstraction (aws-c-common, openssl)
- [x] s2n-tls - TLS implementation (openssl)
- [x] aws-c-io - I/O and event loops (aws-c-cal, s2n-tls)
- [x] aws-c-compression - Huffman coding (aws-c-common)
- [x] aws-c-sdkutils - SDK utilities (aws-c-common)
- [x] aws-c-http - HTTP/1.1 and HTTP/2 (aws-c-io, aws-c-compression)
- [x] aws-c-auth - SigV4 signing (aws-c-http, aws-c-sdkutils, aws-c-cal)
- [x] aws-c-s3 - S3 client (aws-c-auth, aws-checksums, aws-c-http)
- [x] aws-c-mqtt - MQTT protocol (aws-c-http, aws-c-io)
- [x] aws-c-event-stream - Event streaming (aws-c-io, aws-checksums)

**C++ libraries** (use libcxx.sysroot):
- [x] aws-crt-cpp - C++ wrapper (all aws-c-* above)
- [x] aws-sdk-cpp - Main SDK (aws-crt-cpp, curl, openssl, zlib) - build with: s3, transfer, identity-management, cognito-identity, sts

### Tier 7: Nix (Complete!)
- [x] nix-util
- [x] nix-store
- [x] nix-fetchers
- [x] nix-expr
- [x] nix-flake
- [x] nix-main
- [x] nix-cmd
- [x] nix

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
| meson | `.meson` | Cross-file auto-loaded |
| boost b2 | `libcxx.sysroot` | Custom user-config.jam with clang toolset |
| header-only | base | Just copy headers |

## Known Issues

- Binaries only run on matching glibc version (e.g., Ubuntu Focal = glibc 2.31)

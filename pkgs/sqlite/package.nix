{
  lib,
  stdenv,

  # From scope
  distroName,
  zlib,

  # Injected from nixpkgs
  sqlite,
  tcl,
}:

# SQLite configuration for Nix:
#
# Nix only uses basic SQLite features:
# - Standard SQL (INSERT, UPDATE, DELETE, SELECT with prepared statements)
# - WAL (Write-Ahead Logging) mode
# - Foreign keys
# - Transactions
#
# Nix does NOT use: FTS (full-text search), JSON, R-Tree, Session, Geopoly
#
# We enable a minimal set of CFLAGS for Nix compatibility:
# - SQLITE_ENABLE_COLUMN_METADATA: useful for debugging queries
# - SQLITE_ENABLE_UNLOCK_NOTIFY: for multi-threaded applications
# - SQLITE_SECURE_DELETE: security best practice
# - SQLITE_MAX_VARIABLE_NUMBER: nixpkgs default for larger queries
# - SQLITE_MAX_EXPR_DEPTH: nixpkgs default for complex expressions

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-${sqlite.pname}";
  inherit (sqlite) version src;

  nativeBuildInputs = [
    zlib.sysroot.make
    tcl  # Required for autosetup configure system
  ];

  # SQLite uses autosetup (not autotools), but still accepts --host.
  # Note: --disable-static-shell in autoconf build means "link shell against DLL"
  # not "don't build shell", so we remove the binary in postInstall instead.
  configureFlags = [
    "--host=x86_64-linux-gnu"
    "--disable-shared"
    "--enable-static"
    "--disable-readline"        # No CLI readline support
    "--disable-load-extension"  # We don't need dynamic extension loading
  ];

  # Minimal CFLAGS for Nix compatibility
  env.NIX_CFLAGS_COMPILE = toString [
    "-DSQLITE_ENABLE_COLUMN_METADATA"
    "-DSQLITE_ENABLE_UNLOCK_NOTIFY"
    "-DSQLITE_SECURE_DELETE"
    "-DSQLITE_MAX_VARIABLE_NUMBER=250000"
    "-DSQLITE_MAX_EXPR_DEPTH=10000"
  ];

  # Link against math library (needed for some math operations)
  env.NIX_CFLAGS_LINK = "-lm";

  postInstall = ''
    # Remove the sqlite3 CLI binary - we only want the library
    rm -rf $out/bin
    # Remove shared library (we only want static)
    rm -f $out/lib/*.so*
    # Remove man page for CLI we don't ship
    rm -rf $out/share
  '';

  passthru.sysroot = zlib.sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ finalAttrs.finalPackage ];
  });
})

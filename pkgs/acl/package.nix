{
  lib,
  stdenv,

  # From scope
  distroName,
  attr,

  # Injected from nixpkgs
  acl,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "${distroName}-libacl";
  inherit (acl) version src;

  nativeBuildInputs = [ attr.sysroot.make ];

  configureFlags = [
    "--host=x86_64-linux-gnu"
    "--disable-shared"
    "--enable-static"
  ];

  postInstall = ''
    # Remove binaries - we only need the library
    rm -rf $out/bin

    # Fix pkgconfig to include libattr dependency for static linking
    # libacl uses libattr but doesn't declare it in the .pc file
    echo "Requires.private: libattr" >> $out/lib/pkgconfig/libacl.pc
  '';

  passthru.sysroot = attr.sysroot.override (prev: {
    paths = (prev.paths or [ ]) ++ [ finalAttrs.finalPackage ];
  });
})

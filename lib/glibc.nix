{
  lib,
  fetchurl,
  stdenvNoCC,
  dpkg,
  sysroot,
  distroName,
  distroVersion,
}:
let
  inherit (lib) attrValues importJSON mapAttrsToList;
  inherit (stdenvNoCC.hostPlatform) system;

  debs = importJSON ../${distroName}/glibc.json;
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "${distroName}-glibc";
  version = distroVersion;

  __structuredAttrs = true;

  srcs = mapAttrsToList (name: fetchurl) debs.${system};
  dontUnpack = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out

    for curSrc in "''${srcs[@]}"; do
      ${lib.getExe' dpkg "dpkg-deb"} --fsys-tarfile "$curSrc" | tar --extract --directory=$out
    done

    runHook postInstall
  '';

  fixupPhase = ''
    runHook preFixup

    # Fix absolute symlinks - the kernel follows symlinks literally, ignoring --sysroot.
    # Linker scripts with absolute paths work (LLD applies sysroot), but symlinks don't.
    # Convert absolute symlinks to relative ones.
    find $out -type l -lname '/*' | while read -r link; do
      linkdir=$(dirname "$link")
      target=$(readlink "$link")
      reltarget=$(realpath --relative-to="$linkdir" "$out$target")
      ln -snf "$reltarget" "$link"
    done

    runHook postFixup
  '';

  passthru.sysroot = sysroot.override { paths = [ finalAttrs.finalPackage ]; };
})

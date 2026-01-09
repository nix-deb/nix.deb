{
  nixpkgs,
  systems,
  self,
}:
let
  inherit (nixpkgs) lib;
  inherit (nixpkgs.lib) importJSON listToAttrs mapAttrs;
  distros = importJSON ./distros.json;
in
{
  packages = listToAttrs (
    map (
      system:
      let
        inherit (nixpkgs.legacyPackages.${system}) callPackage;
      in
      {
        name = system;
        value = mapAttrs (
          distroName: distroVersion: callPackage ./package.nix { inherit distroName distroVersion; }
        ) distros;
      }
    ) (import systems)
  );
}

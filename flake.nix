{
  description = "Nix builds for Debian-based distros";

  inputs.nixpkgs.url = "github:nixos/nixpkgs?ref=nixos-unstable";
  inputs.systems.url = "github:nix-systems/x86_64-linux";

  outputs = inputs: import ./lib inputs;
}

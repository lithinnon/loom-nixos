{
  description = "Standalone Nix flake for AMD Loom (hrx-loom)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs =
    { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      hrx-loom = pkgs.python3Packages.callPackage ./package.nix { };
    in
    {
      packages.${system} = {
        inherit hrx-loom;
        default = hrx-loom;
      };

      overlays.default = final: prev: {
        hrx-loom = final.python3Packages.callPackage ./package.nix { };
      };

      nixosModules.default = import ./module.nix;

      devShells.${system}.default = pkgs.mkShell {
        packages = [ hrx-loom ];
      };
    };
}

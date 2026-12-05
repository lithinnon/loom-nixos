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

      checks.${system} = {
        package = hrx-loom;
        nixos-module =
          let
            eval = nixpkgs.lib.nixosSystem {
              inherit system;
              modules = [
                self.nixosModules.default
                {
                  boot.loader.grub.enable = false;
                  fileSystems."/" = {
                    device = "nodev";
                    fsType = "tmpfs";
                  };
                  system.stateVersion = "26.11";
                  services.loom = {
                    enable = true;
                    users = [ "alice" ];
                    enableXdnaUdev = true;
                    serve.enable = true;
                  };
                }
              ];
            };
          in
          pkgs.writeText "loom-nixos-module-eval" ''
            exec=${eval.config.systemd.services.loom-serve.serviceConfig.ExecStart}
            udev=${eval.config.services.udev.extraRules}
          '';
      };
    };
}

{
  description = "Pamaron's Nix packages and patches";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      inherit (nixpkgs) lib;
      forAllSystems =
        f:
        lib.genAttrs [
          "x86_64-linux"
          "aarch64-linux"
        ] (system: f nixpkgs.legacyPackages.${system});
    in
    {
      # One overlay per package, so adding one never changes anything else.
      overlays = {
        cover-thumbnailer = import ./packages/cover-thumbnailer/overlay.nix;
        foot = import ./packages/foot/overlay.nix;
        thunar = import ./packages/thunar/overlay.nix;
      };

      # Thunar and cover-thumbnailer set up together.
      nixosModules.thunar = ./packages/thunar/module.nix;

      packages = forAllSystems (pkgs: {
        inherit (pkgs.extend self.overlays.cover-thumbnailer) cover-thumbnailer;
        inherit (pkgs.extend self.overlays.foot) foot;
        inherit (pkgs.extend self.overlays.thunar) thunar;
      });

      checks = forAllSystems (pkgs: {
        foot = pkgs.callPackage ./packages/foot/test.nix {
          inherit (self.packages.${pkgs.stdenv.hostPlatform.system}) foot;
        };
        # cover-thumbnailer tests itself while building.
        inherit (self.packages.${pkgs.stdenv.hostPlatform.system}) cover-thumbnailer thunar;
        # The software of a NixOS system that only imports the Thunar module.
        thunar-module =
          (lib.nixosSystem {
            modules = [
              self.nixosModules.thunar
              { nixpkgs.hostPlatform = pkgs.stdenv.hostPlatform.system; }
            ];
          }).config.system.path;
      });

      formatter = forAllSystems (pkgs: pkgs.nixfmt);
    };
}

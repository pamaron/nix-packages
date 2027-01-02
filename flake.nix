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
        dlss5vklayer = final: _: { dlss5vklayer = final.callPackage ./packages/dlss5vklayer { }; };
        foot = import ./packages/foot/overlay.nix;
        gods-eye-view = final: _: { gods-eye-view = final.callPackage ./packages/gods-eye-view { }; };
        thunar = import ./packages/thunar/overlay.nix;
        workspace-capture = final: _: {
          workspace-capture = final.callPackage ./packages/workspace-capture { };
        };
      };

      # Thunar and cover-thumbnailer set up together.
      nixosModules.thunar = ./packages/thunar/module.nix;

      packages = forAllSystems (
        pkgs:
        {
          inherit (pkgs.extend self.overlays.cover-thumbnailer) cover-thumbnailer;
          inherit (pkgs.extend self.overlays.foot) foot;
          inherit (pkgs.extend self.overlays.gods-eye-view) gods-eye-view;
          inherit (pkgs.extend self.overlays.thunar) thunar;
          inherit (pkgs.extend self.overlays.workspace-capture) workspace-capture;
        }
        # Its project only publishes files for this kind of computer.
        // lib.optionalAttrs pkgs.stdenv.hostPlatform.isx86_64 {
          inherit (pkgs.extend self.overlays.dlss5vklayer) dlss5vklayer;
        }
      );

      checks = forAllSystems (pkgs: {
        foot = pkgs.callPackage ./packages/foot/test.nix {
          inherit (self.packages.${pkgs.stdenv.hostPlatform.system}) foot;
        };
        # cover-thumbnailer tests itself while building.
        inherit (self.packages.${pkgs.stdenv.hostPlatform.system})
          cover-thumbnailer
          gods-eye-view
          thunar
          workspace-capture
          ;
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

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
      overlays.foot = import ./packages/foot/overlay.nix;

      packages = forAllSystems (pkgs: {
        foot = (self.overlays.foot pkgs pkgs).foot;
      });

      checks = forAllSystems (pkgs: {
        foot = pkgs.callPackage ./packages/foot/test.nix {
          inherit (self.packages.${pkgs.stdenv.hostPlatform.system}) foot;
        };
      });

      formatter = forAllSystems (pkgs: pkgs.nixfmt);
    };
}

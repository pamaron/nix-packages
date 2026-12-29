# Thunar with folder previews and plain sidebar icons, all in one import.
{ lib, pkgs, ... }:
{
  nixpkgs.overlays = [
    (import ./overlay.nix)
    (import ../cover-thumbnailer/overlay.nix)
  ];

  programs.thunar.enable = lib.mkDefault true;
  # Makes the previews.
  services.tumbler.enable = lib.mkDefault true;
  environment.systemPackages = [ pkgs.cover-thumbnailer ];
}

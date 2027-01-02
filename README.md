# Pamaron Nix packages

Small fixes and packages from [Pamaron](https://pamaron.com), free for anyone to use.

**Fixes to apps you may already have**

| Package | What it changes | Original project |
| --- | --- | --- |
| [cover-thumbnailer](packages/cover-thumbnailer) | Shows what is inside a folder on its icon, for photos, videos and PDFs | [Cover Thumbnailer](https://github.com/flozz/cover-thumbnailer) by Fabien Loison |
| [foot](packages/foot) | Removes the padding when the terminal is fullscreen | [foot](https://codeberg.org/dnkl/foot) by Daniel Eklöf |
| [thunar](packages/thunar) | Keeps plain folder icons in the sidebar and address bar when folder previews are on | [Thunar](https://gitlab.xfce.org/xfce/thunar) by the Xfce team |

**Apps and tools that aren't in nixpkgs**

| Package | What it does | Made by |
| --- | --- | --- |
| [dlss5vklayer](packages/dlss5vklayer) | Passes games through NVIDIA's neural rendering. Experimental, and needs a file from NVIDIA | [bmitch87](https://github.com/bmitch87/DLSS5VKLayer), packaged by us |
| [gods-eye-view](packages/gods-eye-view) | Live flights, ships, satellites and cameras on a 3D globe, in your app menu | [Bilawal Sidhu](https://github.com/bilawalsidhu/gods-eye-view), packaged by us |
| [workspace-capture](packages/workspace-capture) | Takes a picture of any Hyprland workspace without switching to it | Pamaron |

Looking for our desktop? It is in [PamShell](https://github.com/pamaron/pamshell).

## Try a package

You need [Nix](https://nixos.org/download/) with [flakes](https://wiki.nixos.org/wiki/Flakes) turned on.

```sh
nix run github:pamaron/nix-packages#foot
```

## Add it to your NixOS config

```nix
{
  inputs.pamaron.url = "github:pamaron/nix-packages";

  outputs = { nixpkgs, pamaron, ... }: {
    nixosConfigurations.my-computer = nixpkgs.lib.nixosSystem {
      modules = [
        ./configuration.nix
        { nixpkgs.overlays = [ pamaron.overlays.foot ]; }
      ];
    };
  };
}
```

For Thunar with folder previews, add `pamaron.nixosModules.thunar` to your modules instead. It [sets up everything](packages/thunar) in one line.

Each package has its own overlay, so adding one leaves everything else as it was. The `foot` and `thunar` overlays patch the version already in your nixpkgs. The other overlays add a package under its own name. An overlay does not install anything by itself, so keep the package in your config as usual.

Not using Nix? The [foot](packages/foot) and [thunar](packages/thunar) folders have a plain patch and steps for applying it.

## Licence

The Nix files are under the [MIT licence](LICENSE). Everything that changes another project follows that project's licence, kept in the package's folder. These packages are unofficial and not connected to the original projects.

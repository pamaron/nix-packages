# Pamaron Nix packages

Small fixes and packages from [Pamaron](https://pamaron.com), free for anyone to use.

| Package | What it changes | Original project |
| --- | --- | --- |
| [foot](packages/foot) | Removes the padding when the terminal is fullscreen | [foot](https://codeberg.org/dnkl/foot) by Daniel Eklöf |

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

Each package has its own overlay, so adding one leaves everything else as it was. An overlay patches the version already in your nixpkgs. It does not install the package, so keep `foot` in your packages as usual.

Not using Nix? Each package folder has the plain patch and steps for applying it.

## Licence

The Nix files are under the [MIT licence](LICENSE). Each patch follows the licence of the project it changes, kept in that package's folder. These packages are unofficial and not connected to the original projects.

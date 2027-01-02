# DLSS5VKLayer for NixOS

[DLSS5VKLayer](https://github.com/bmitch87/DLSS5VKLayer) is an experimental layer that passes a game's frames through NVIDIA's neural rendering on Linux. This package makes its release run on NixOS, with Steam too.

**You need a file we can't give you.** NVIDIA's model, `nvngx_dlssnr.dll`, isn't included. Without it, games run as usual and nothing changes.

**We haven't confirmed the result.** The app and its helper start, and a test app draws with the layer loaded. We have not seen neural rendering working in a game.

## What is different from the original

- The app, the helper and the layer share a folder in your home instead of `/tmp`. Steam on NixOS has a `/tmp` of its own, so they couldn't find each other.
- `dlssnr-run` turns the layer on for one game only.
- `dlssnr-upscale` also draws the game at 1280×720 and enlarges it to 1920×1080 with FSR in [Gamescope](https://github.com/ValveSoftware/gamescope). It includes a [fix for mouse stutter](https://github.com/ValveSoftware/gamescope/issues/1626) on NVIDIA.

## Set it up

Add the overlay as the [main README](../../README.md) shows, then put the package in `environment.systemPackages` and, so that games can find the layer, in both of these:

```nix
hardware.graphics = {
  extraPackages = [ pkgs.dlss5vklayer ];
  extraPackages32 = [ pkgs.dlss5vklayer ];
};
```

Then give it the model and open the app:

```sh
dlssnr-helper setup
dlssnr-helper import-binaries /path/to/folder-with-the-dll
dlssnr-helper doctor
dlssnr-gui
```

Start the helper in the app, and use one of these as the game's launch options in Steam:

```text
dlssnr-run %command%
dlssnr-upscale %command%
```

On a laptop with two graphics chips, put `nvidia-offload` in front of `%command%` for the first, and in front of `dlssnr-upscale` for the second.

To change the sizes, set `DLSSNR_GAME_WIDTH`, `DLSSNR_GAME_HEIGHT`, `DLSSNR_OUTPUT_WIDTH` and `DLSSNR_OUTPUT_HEIGHT`.

## Good to know

- Only for 64-bit Intel and AMD computers with an NVIDIA card. It installs the original project's ready-made files.
- A game that starts is not proof that the layer works. Look in `~/.local/state/dlssnr/helper.log`.
- Gamescope 3.16.23 crashed for us when the game closed, with or without this layer.
- If you used the original version before, stop its helper first. Then change `shm=` in `~/.config/dlssnr/config.ini` to the full path of `~/.local/share/dlssnr/runtime/shm.bin`.

## Credits

DLSS5VKLayer is made by bmitch87, under the [AGPL 3.0](LICENSE), and so are the scripts here. This package is unofficial and not connected to them or to NVIDIA. Please report problems with it [here](https://github.com/pamaron/nix-packages/issues).

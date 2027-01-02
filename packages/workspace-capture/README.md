# workspace-capture

Takes a picture of any [Hyprland](https://hypr.land) workspace without switching to it. We made it for workspace previews.

```sh
workspace-capture 2 > workspace-2.ppm
```

The number is the workspace's name, so named workspaces work too. The picture is a [PPM](https://netpbm.sourceforge.net/doc/ppm.html), which ImageMagick and ffmpeg can turn into anything else.

## Install

**Nix:** see the [main README](../../README.md). To try it on a workspace:

```sh
nix run github:pamaron/nix-packages#workspace-capture -- 2 > workspace-2.ppm
```

**Other systems:** [`capture.c`](capture.c) is the whole program. The build steps are in [`default.nix`](default.nix).

## Good to know

- Windows you hide from screen sharing with `no_screen_share` stay hidden here too. The [test](test_capture.py) checks this.
- It never changes the workspace you are on, or which window has focus.
- It needs Hyprland with `hyprland-workspace-image-capture-source-v1`. We built and tested it with Hyprland 0.57.
- If Hyprland can't do it, the program stops with exit code 77 and doesn't take a picture of the whole screen instead.

## Licence

Made by [Pamaron](https://pamaron.com), under the [MIT licence](LICENSE). Please report problems [here](https://github.com/pamaron/nix-packages/issues).

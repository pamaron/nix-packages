# Thunar with plain folder icons in the sidebar

When a tool such as our [cover-thumbnailer](../cover-thumbnailer) adds previews to folder icons, [Thunar](https://gitlab.xfce.org/xfce/thunar) also uses them in the sidebar, folder tree and address bar. They are too small to read there. This patch keeps the normal folder icon in those places. The main view still shows previews.

| Before | After |
| --- | --- |
| ![Sidebar with tiny cluttered previews](images/before.png) | ![Sidebar with plain folder icons](images/after.png) |

## Install

**NixOS:** add the overlay, then turn Thunar on. Plugins keep working.

```nix
nixpkgs.overlays = [ pamaron.overlays.thunar ];
programs.thunar.enable = true;
```

See the [main README](../../README.md) for adding `pamaron` to your flake. Run `thunar -q` afterwards, because Thunar can keep running in the background.

**Other systems:** apply the patch to Thunar's source, then build it as usual.

```sh
git clone --branch thunar-4.20.11 https://gitlab.xfce.org/xfce/thunar.git
cd thunar
curl -LO https://raw.githubusercontent.com/pamaron/nix-packages/main/packages/thunar/navigation-icons.patch
git apply navigation-icons.patch
```

Built with Thunar 4.20.9 and 4.20.11. It does not fit Thunar's development version yet.

## Credits

Thunar is made by the [Xfce](https://xfce.org) team. The patch is by [Pamaron](https://pamaron.com), under Thunar's licence, [GPL 2.0 or later](LICENSE). This is an unofficial change, so please report problems [here](https://github.com/pamaron/nix-packages/issues) and not to Xfce.

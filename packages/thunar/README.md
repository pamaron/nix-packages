# Thunar with folder previews

Two changes to the [Thunar](https://gitlab.xfce.org/xfce/thunar) file manager that work well together:

1. **Folder previews.** Folder icons show up to four photos, videos or PDFs from inside. This comes from our [cover-thumbnailer](../cover-thumbnailer).
2. **Plain icons in the sidebar.** Thunar also puts previews in the sidebar, folder tree and address bar, where they are too small to read. Our patch keeps the normal folder icon there.

![Folder icons showing the pictures inside](../cover-thumbnailer/images/after.png)

| Sidebar before | Sidebar after |
| --- | --- |
| ![Sidebar with tiny cluttered previews](images/before.png) | ![Sidebar with plain folder icons](images/after.png) |

## Install both on NixOS

Add `pamaron` to your flake as shown in the [main README](../../README.md), then add one line to your modules:

```nix
modules = [
  ./configuration.nix
  pamaron.nixosModules.thunar
];
```

This turns on Thunar, the previews and the plain sidebar icons. Add plugins with `programs.thunar.plugins` as usual. Log out and back in to start seeing previews.

## Install only one

- **Only the previews:** see [cover-thumbnailer](../cover-thumbnailer).
- **Only the plain sidebar icons:** add the overlay and turn Thunar on. Run `thunar -q` afterwards, because Thunar can keep running in the background.

  ```nix
  nixpkgs.overlays = [ pamaron.overlays.thunar ];
  programs.thunar.enable = true;
  ```

## Without Nix

Apply the sidebar patch to Thunar's source, then build it as usual.

```sh
git clone --branch thunar-4.20.11 https://gitlab.xfce.org/xfce/thunar.git
cd thunar
curl -LO https://raw.githubusercontent.com/pamaron/nix-packages/main/packages/thunar/navigation-icons.patch
git apply navigation-icons.patch
```

The patch was built with Thunar 4.20.9 and 4.20.11. It does not fit Thunar's development version yet.

## Credits

Thunar is made by the [Xfce](https://xfce.org) team. The sidebar patch is by [Pamaron](https://pamaron.com), under Thunar's licence, [GPL 2.0 or later](LICENSE). The previews have [their own credits](../cover-thumbnailer#credits). This is an unofficial change, so please report problems [here](https://github.com/pamaron/nix-packages/issues) and not to Xfce.

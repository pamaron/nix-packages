# Folder previews for Thunar

Shows up to four photos, videos or PDFs from inside a folder on the folder's icon. Based on [Cover Thumbnailer](https://github.com/flozz/cover-thumbnailer) 0.10.3.

**Before**

![Plain folder icons](images/before.png)

**After**

![Folder icons showing the pictures inside](images/after.png)

## What we changed

- Videos and PDFs get previews too, not only pictures.
- Every folder is treated the same. The original has separate styles for music, picture and other folders.
- Previews look like photo cards inside a blue folder.
- A slow or broken file can't hold things up. Each video or PDF gets two seconds, and no new file is started after six seconds in a folder.

Only files directly inside the folder count. Hidden files and links are skipped, and a folder with nothing to preview keeps its normal icon.

## Install

**The easy way on NixOS:** the [thunar](../thunar) page has one line that sets up these previews together with plain sidebar icons.

**Only the previews:**

```nix
nixpkgs.overlays = [ pamaron.overlays.cover-thumbnailer ];
environment.systemPackages = [ pkgs.cover-thumbnailer ];
programs.thunar.enable = true;
services.tumbler.enable = true;
```

See the [main README](../../README.md) for adding `pamaron` to your flake. Log out and back in to start seeing previews.

The original settings app is included, but its music and picture options no longer do anything. The list of ignored folders still works, and it applies to the folders inside the ones you list.

## Credits

Cover Thumbnailer is made by Fabien Loison. The folder picture is based on the [Papirus](https://github.com/PapirusDevelopmentTeam/papirus-icon-theme) icon theme. The changes are by [Pamaron](https://pamaron.com). Everything here is under the [GPL 3.0](LICENSE) or later, except the Papirus artwork, which is GPL 3.0. This is an unofficial version, so please report problems [here](https://github.com/pamaron/nix-packages/issues).

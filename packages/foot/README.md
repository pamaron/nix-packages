# foot without padding in fullscreen

[foot](https://codeberg.org/dnkl/foot) keeps its `pad` setting in fullscreen. This patch drops the padding while the window is fullscreen and brings it back afterwards, so the text can use the whole screen. There is nothing new to configure.

| Before | After |
| --- | --- |
| ![Fullscreen foot with an empty border around the text](images/before.png) | ![Fullscreen foot with text up to the edges](images/after.png) |

Both pictures use `pad=50x50`.

## Install

**Nix:** see the [main README](../../README.md).

**Other systems:** apply the patch to foot's source, then follow foot's [install guide](https://codeberg.org/dnkl/foot/src/branch/master/INSTALL.md).

```sh
git clone --branch 1.29.0 https://codeberg.org/dnkl/foot.git
cd foot
curl -LO https://raw.githubusercontent.com/pamaron/nix-packages/main/packages/foot/fullscreen-padding.patch
git apply fullscreen-padding.patch
```

Built and tested with foot 1.27.0 and 1.29.0. It also applies to 1.28.0.

## Good to know

- Only fullscreen changes. Maximised windows keep their padding.
- A few pixels can stay empty at the right and bottom, because the screen is rarely an exact number of characters wide or tall. Adding `center` to `pad` shares them between the sides.

## Problems

This is an unofficial change, so please report problems [here](https://github.com/pamaron/nix-packages/issues) and not to foot. foot also [does not accept anything made with AI](https://codeberg.org/dnkl/foot/src/branch/master/CONTRIBUTING.md), and AI was used on this patch and its packaging, so please don't submit it there.

## Credits

foot is made by Daniel Eklöf and its contributors. The fullscreen patch is by [Pamaron](https://pamaron.com). Both are under the [MIT licence](LICENSE).

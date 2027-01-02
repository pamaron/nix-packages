# God's Eye View as an app

[God's Eye View](https://github.com/bilawalsidhu/gods-eye-view) shows live flights, ships, satellites and public cameras on a 3D globe. This package adds it to your app menu, with nothing else to install.

```sh
nix run github:pamaron/nix-packages#gods-eye-view
```

It starts on your own computer and opens `http://127.0.0.1:4173` in your browser.

## Good to know

- **The first start takes longer.** The app needs a folder it can write to, so it copies itself to `~/.local/share/gods-eye-view` first. That takes about 700 MB. It does this again after each update.
- **Your keys** go in `~/.config/gods-eye-view/.env`. The app works without any, and [its guide](https://github.com/bilawalsidhu/gods-eye-view#-api-keys) says what each one adds. If you make that file, it replaces the app's own `.env` at every start.
- **Not for business use as it is.** The code is MIT, but some of the maps and pictures inside it are for non-commercial use only. The [licence](LICENSE) lists them.
- **Another address:** set `GEV_PORT` or `GEV_HOST`. Only your computer can open it unless you change the host.

## Credits

God's Eye View is made by Bilawal Sidhu and its contributors, under the [MIT licence](LICENSE). The name is a trademark of Metaversity LLC. This package is unofficial, so please report problems with it [here](https://github.com/pamaron/nix-packages/issues) and not to them.

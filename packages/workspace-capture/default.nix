{
  lib,
  stdenv,
  pkg-config,
  wayland,
  wayland-scanner,
  wayland-protocols,
  hyprland-protocols,
}:
stdenv.mkDerivation {
  pname = "workspace-capture";
  version = "0.1";
  src = lib.fileset.toSource {
    root = ./.;
    fileset = ./capture.c;
  };
  nativeBuildInputs = [
    pkg-config
    wayland-scanner
  ];
  buildInputs = [ wayland ];
  buildPhase = ''
    generate() {
      wayland-scanner client-header "$1" "$2.h"
      wayland-scanner private-code "$1" "$2.c"
    }
    generate ${wayland-protocols}/share/wayland-protocols/staging/ext-foreign-toplevel-list/ext-foreign-toplevel-list-v1.xml foreign-toplevel
    generate ${wayland-protocols}/share/wayland-protocols/staging/ext-workspace/ext-workspace-v1.xml workspace
    generate ${wayland-protocols}/share/wayland-protocols/staging/ext-image-capture-source/ext-image-capture-source-v1.xml capture-source
    generate ${wayland-protocols}/share/wayland-protocols/staging/ext-image-copy-capture/ext-image-copy-capture-v1.xml image-copy
    generate ${hyprland-protocols}/share/hyprland-protocols/protocols/hyprland-workspace-image-capture-source-v1.xml workspace-source
    $CC -O2 -Wall -Wextra -Wno-unused-parameter capture.c workspace.c capture-source.c image-copy.c workspace-source.c foreign-toplevel.c \
      $(pkg-config --cflags --libs wayland-client) -o workspace-capture
  '';
  installPhase = ''
    install -Dm755 workspace-capture $out/bin/workspace-capture
  '';
  meta = {
    description = "Takes a picture of any Hyprland workspace without switching to it";
    homepage = "https://github.com/pamaron/nix-packages";
    license = lib.licenses.mit;
    mainProgram = "workspace-capture";
    platforms = lib.platforms.linux;
  };
}

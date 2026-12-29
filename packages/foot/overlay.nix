final: prev: {
  foot = prev.foot.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ ./fullscreen-padding.patch ];
  });
}

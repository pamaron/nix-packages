final: prev: {
  # Patch the unwrapped package, so plugins added to `thunar` still work.
  thunar-unwrapped = prev.thunar-unwrapped.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ ./navigation-icons.patch ];
  });
}

# Opens foot in a headless sway and compares the text grid in and out of
# fullscreen. Needs sway, swaymsg and foot on PATH.
set -euo pipefail

work=$(mktemp -d)
sway_pid=
trap '[ -z "$sway_pid" ] || kill "$sway_pid" 2>/dev/null || true; rm -rf "$work"' EXIT

export XDG_RUNTIME_DIR=$work/run SWAYSOCK=$work/run/sway.sock LC_ALL=C.UTF-8
export WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_LIBINPUT_NO_DEVICES=1
unset WAYLAND_DISPLAY DISPLAY
mkdir -m 700 "$XDG_RUNTIME_DIR"

cat > "$work/sway" <<EOF
output HEADLESS-1 resolution 1280x800
default_border none
xwayland disable
EOF
sway -c "$work/sway" > "$work/sway.log" 2>&1 &
sway_pid=$!

fail() {
  echo "FAIL: $*" >&2
  tail -n 20 "$work"/*.log >&2
  exit 1
}

for _ in $(seq 100); do
  swaymsg -t get_version > /dev/null 2>&1 && break
  sleep 0.1
done
swaymsg -t get_version > /dev/null || fail "sway did not start"
WAYLAND_DISPLAY=$(basename "$(find "$XDG_RUNTIME_DIR" -name 'wayland-*' ! -name '*.lock')")
export WAYLAND_DISPLAY

# Print the grid as "ROWS COLS" once it has held still for half a second.
grid() {
  local last= now same=0
  for _ in $(seq 100); do
    sleep 0.1
    now=$(cat "$work/size" 2>/dev/null || true)
    if [ -n "$now" ] && [ "$now" = "$last" ]; then same=$((same + 1)); else same=0; fi
    [ "$same" -ge 5 ] && { echo "$now"; return; }
    last=$now
  done
  return 1
}

open_foot() {
  rm -f "$work/size"
  foot -c /dev/null -o font=monospace:size=12 -o pad="$1" \
    sh -c 'while :; do stty size > "$0.new" && mv "$0.new" "$0"; sleep 0.05; done' \
    "$work/size" > "$work/foot.log" 2>&1 &
  foot_pid=$!
}

# What the whole screen holds without any padding.
open_foot 0x0
swaymsg fullscreen enable > /dev/null
full=$(grid) || fail "foot did not start"
kill "$foot_pid"; wait "$foot_pid" || true

# Without gaps the window keeps its size when it goes fullscreen; with gaps it
# grows. The padding has to go away in both cases.
for gaps in 0 40; do
  swaymsg gaps inner all set "$gaps" > /dev/null
  swaymsg gaps inner "$gaps" > /dev/null
  open_foot 100x100
  windowed=$(grid) || fail "foot did not start"
  swaymsg fullscreen enable > /dev/null
  fullscreen=$(grid)
  swaymsg fullscreen disable > /dev/null
  restored=$(grid)
  kill "$foot_pid"; wait "$foot_pid" || true

  echo "gaps $gaps: full screen $full | windowed $windowed | fullscreen $fullscreen | restored $restored"
  [ "$windowed" != "$full" ] || fail "padding missing in a normal window"
  [ "$fullscreen" = "$full" ] || fail "padding still present in fullscreen"
  [ "$restored" = "$windowed" ] || fail "padding not restored after fullscreen"
done
echo PASS

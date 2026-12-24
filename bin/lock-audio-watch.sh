#!/usr/bin/env bash
set -u

preserve_mute=0
if [[ "${1:-}" == "--preserve-mute" ]]; then
  preserve_mute=1
fi

state_file="${XDG_RUNTIME_DIR:-/tmp}/lock-audio-watch-was-muted"

is_muted() {
  wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null | grep -q '\[MUTED\]'
}

on_lock() {
  if [[ "$preserve_mute" -eq 1 ]]; then
    if is_muted; then
      printf '1\n' > "$state_file"
    else
      printf '0\n' > "$state_file"
    fi
  fi
  wpctl set-mute @DEFAULT_AUDIO_SINK@ 1
}

on_unlock() {
  if [[ "$preserve_mute" -eq 1 && -f "$state_file" ]]; then
    was_muted="$(cat "$state_file" 2>/dev/null || echo 0)"
    rm -f "$state_file"
    if [[ "$was_muted" == "1" ]]; then
      return
    fi
  fi
  wpctl set-mute @DEFAULT_AUDIO_SINK@ 0
}

dbus-monitor --session "type='signal',interface='org.gnome.ScreenSaver',member='ActiveChanged'" |
while read -r line; do
  case "$line" in
    *"boolean true"*)
      on_lock
      ;;
    *"boolean false"*)
      on_unlock
      ;;
  esac
done

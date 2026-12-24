# Zorin Lock Audio Watch

[![ShellCheck](https://github.com/<your-username>/zorin-lock-audio-watch/actions/workflows/shellcheck.yml/badge.svg?branch=main)](https://github.com/<your-username>/zorin-lock-audio-watch/actions/workflows/shellcheck.yml)

A lightweight user daemon for **Zorin OS** (PipeWire + WirePlumber) that automatically mutes the default audio sink when the screen locks and unmutes it when you unlock, with optional preservation of prior manual mute state.

## How It Works

`bin/lock-audio-watch.sh` monitors the D-Bus session signal `org.gnome.ScreenSaver.ActiveChanged` via `dbus-monitor` and toggles mute state with `wpctl set-mute @DEFAULT_AUDIO_SINK@`:

- `boolean true` (locked) -> mutes default sink (`1`) and optionally records whether it was already muted
- `boolean false` (unlocked) -> unmutes default sink (`0`), unless `--preserve-mute` determines it was already muted before locking

`systemd/lock-audio-watch.service` runs the watcher as a `systemd` user unit after `graphical-session.target`.

## Requirements

- Zorin OS (tested with PipeWire + WirePlumber)
- `wpctl` (`command -v wpctl` returns `/usr/bin/wpctl`)
- `dbus-monitor`
- `systemd` user session

Verify your audio CLI before installing:

```bash
command -v wpctl && echo "pipewire" || (command -v pactl && echo "pulseaudio")
wpctl set-mute @DEFAULT_AUDIO_SINK@ 1
wpctl set-mute @DEFAULT_AUDIO_SINK@ 0
```

## Quick Install

```bash
git clone [https://github.com/](https://github.com/)<your-username>/zorin-lock-audio-watch.git
cd zorin-lock-audio-watch
./install.sh
```

## Manual Install

```bash
mkdir -p ~/.local/bin ~/.config/systemd/user
cp bin/lock-audio-watch.sh ~/.local/bin/lock-audio-watch.sh
chmod +x ~/.local/bin/lock-audio-watch.sh
cp systemd/lock-audio-watch.service ~/.config/systemd/user/lock-audio-watch.service

systemctl --user daemon-reload
systemctl --user enable --now lock-audio-watch.service
```

## Preserving Manual Mute State (`--preserve-mute`)

Pass `--preserve-mute` to `bin/lock-audio-watch.sh` (or add it to `ExecStart` in `systemd/lock-audio-watch.service`) so unlocking only unmutes `@DEFAULT_AUDIO_SINK@` if it was not already muted before locking.

```ini
[Service]
ExecStart=%h/.local/bin/lock-audio-watch.sh --preserve-mute
Restart=always
RestartSec=3
```

After editing the unit file, reload and restart:

```bash
systemctl --user daemon-reload
systemctl --user restart lock-audio-watch.service
```

### Limitations

- **Single state file per user session:** State is stored in `${XDG_RUNTIME_DIR:-/tmp}/lock-audio-watch-was-muted` (paired with an atomic `lock-audio-watch.locked` directory guard), so concurrent lock watchers for the same user can overwrite each other.
- **No per-sink tracking:** Only `@DEFAULT_AUDIO_SINK@` is checked; if your default sink changes while locked, the saved mute flag may not match the new device.
- **Unclean restarts mid-lock:** If the service restarts or crashes while the screen is locked, the state file or lock directory may be missing or stale on unlock (falling back to unmuting).
- **PipeWire-specific check:** `is_muted` relies on `wpctl get-volume @DEFAULT_AUDIO_SINK@` reporting `[MUTED]`.

## Day-to-Day Management

- **Check status:**
  ```bash
  systemctl --user status lock-audio-watch.service
  ```
- **Restart after editing the script or unit:**
  ```bash
  systemctl --user restart lock-audio-watch.service
  ```
- **Pause / stop temporarily:**
  ```bash
  systemctl --user stop lock-audio-watch.service
  ```
- **Follow live logs:**
  ```bash
  journalctl --user -u lock-audio-watch.service -f
  ```
- **Remove / uninstall completely:**
  ```bash
  systemctl --user disable --now lock-audio-watch.service
  rm -f ~/.config/systemd/user/lock-audio-watch.service ~/.local/bin/lock-audio-watch.sh
  systemctl --user daemon-reload
  ```

## CI & Local Linting

GitHub Actions runs **ShellCheck** on pushes to `main` and on pull requests via `.github/workflows/shellcheck.yml` (checking `bin/lock-audio-watch.sh` and `install.sh` at `warning` severity).

To run the same check locally before committing:

```bash
shellcheck -S warning bin/lock-audio-watch.sh install.sh
```

## Caveats & Notes

- **Always-unmute behavior (without `--preserve-mute`):** Unlocking turns sound back on even if you manually muted before locking.
- **Session differences:** Desktops other than GNOME session lock signals (for example, XFCE on Zorin Lite or `logind` idle locks) may require adjusting the D-Bus match rule.
- **PulseAudio fallback:** If a machine uses `pactl` instead of `wpctl`, adapt the mute/unmute calls to `pactl set-sink-mute @DEFAULT_SINK@ 1` and `0`.

## License

MIT License. See [LICENSE](LICENSE).

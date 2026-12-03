# Multiple terminals over one SSH session: tmux

Quickest option with nothing installed: open another macOS Terminal tab (Cmd+T) and `ssh` into the Pi again.

For several panes inside one SSH session that survive a dropped connection, use tmux on the Pi:

```bash
sudo apt install tmux
tmux new -s lesson
```

| Keys | Action |
| --- | --- |
| `Ctrl+b` then `%` | Split side by side |
| `Ctrl+b` then `"` | Split top / bottom |
| `Ctrl+b` then arrow | Move between panes |
| `Ctrl+b` then `c` | New full-screen window |
| `Ctrl+b` then `d` | Detach (everything keeps running) |
| `tmux attach -t lesson` | Reattach later, even from a new SSH login |

Lesson use: `journalctl -fu wpa_supplicant` in one pane, `nmcli con down/up STARLINK` in the other. SSH in over the RPI-PROTO-WIFI hotspot, which stays up while the Starlink link bounces; if SSH drops anyway, reconnect and `tmux attach`.

`screen` does the same job and is older. iTerm2 on the Mac has split panes (Cmd+D), but those are separate SSH sessions and don't survive a disconnect.

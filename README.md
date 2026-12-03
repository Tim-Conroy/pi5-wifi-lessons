# Pi 5 Wi-Fi Lessons — Bros Who Know Stuff

Lesson plans, diagrams and reference material for the **Wi-Fi on Raspberry Pi 5 / Trixie** YouTube series, built around a Pi 5 travel router.

## The lab

| Part | Role |
| --- | --- |
| Raspberry Pi 5, Raspberry Pi OS Trixie 64-bit (Debian 13) | Travel router |
| Onboard Wi-Fi, `phy0` / `wlan0` (brcmfmac) | Upstream client to Starlink (NetworkManager + wpa_supplicant) |
| ALFA AWUS036ACS, `phy1` / `wlan1` (rtw88 8821au) | Hotspot AP RPI-PROTO-WIFI (hostapd, 192.168.50.1, WPA2/WPA3 transition) |
| Pi-hole, nftables, WireGuard | DNS + DHCP, firewall / NAT with VPN kill switch, VPN (`wg0`) |

## Contents

| Path | What it is |
| --- | --- |
| [lessons/01-wpa_supplicant.md](lessons/01-wpa_supplicant.md) | Full lesson: what wpa_supplicant is, why it matters, what it does, who talks to it, where it lives, who updates it, `wpa_cli`, demo |
| [lessons/02-iw-vs-wpa_supplicant.md](lessons/02-iw-vs-wpa_supplicant.md) | How `iw` relates to wpa_supplicant (siblings on nl80211) |
| [diagrams/](diagrams/) | Stack diagram, 4-way handshake diagram, ASCII version for overlays |
| [reference/commands.md](reference/commands.md) | Router command reference and gotchas |
| [reference/who-maintains-wpa_supplicant.md](reference/who-maintains-wpa_supplicant.md) | Upstream vs Debian vs Raspberry Pi |
| [reference/tmux.md](reference/tmux.md) | Multiple terminals over one SSH session |
| [scripts/router-report.sh](scripts/router-report.sh) | Read-only setup report with secrets redacted |
| [skill/](skill/) | Claude skill (`SKILL.md`) and printable PDF for building future lessons |

![wpa_supplicant stack](diagrams/wpa_supplicant-stack.png)

## Run the setup report

```bash
curl -O https://raw.githubusercontent.com/Tim-Conroy/pi5-wifi-lessons/main/scripts/router-report.sh   
bash router-report.sh   # writes ~/router-report.txt
```

Always check the output for secrets before sharing it.

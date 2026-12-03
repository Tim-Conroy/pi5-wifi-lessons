---
name: pi-linux-lesson-builder
description: Build YouTube lesson plans and diagrams for Linux / Raspberry Pi networking topics (Wi-Fi, wpa_supplicant, hostapd, iw, nmcli, nftables, WireGuard, Pi-hole), tailored to Tim's Pi 5 Trixie travel router.
---

# pi-linux-lesson-builder

## The lab this skill assumes

| Item | Setting |
| --- | --- |
| Board / OS | Raspberry Pi 5, Raspberry Pi OS Trixie 64-bit (Debian 13) |
| Upstream (internet) | Onboard `phy0` / `wlan0` (brcmfmac). Client to Starlink (SSID MyMini, 5 GHz), NetworkManager profile `STARLINK`, which runs wpa_supplicant on it |
| Access point | ALFA AWUS036ACS (AC600), `phy1` / `wlan1`, in-kernel rtw88 8821au driver. hostapd hotspot RPI-PROTO-WIFI at 192.168.50.1, 2.4 GHz ch 6, WPA2/WPA3 transition (`WPA-PSK SAE`, `ieee80211w=1`, `sae_pwe=2`). NetworkManager excluded by MAC |
| Also running | Pi-hole (DNS + DHCP), nftables (firewall / NAT, VPN kill switch), WireGuard (`wg0`) |
| Access from Mac | SSH from macOS Terminal; tmux on the Pi for multiple panes |

Always confirm interface roles before writing commands (`iw dev`, `nmcli dev status`). Never assume which interface is the client: on this build it is `wlan0`, and the ALFA is the AP.

## Lesson-plan workflow

Produce a lesson doc with these sections, in this order:

1. **Lesson overview:** goal in one sentence, where it fits in the series, the lab, a one-line hook, running order.
2. **One section per student question** (Q1, Q2, ...): direct answer first, then short bullets. Tag questions so diagrams can reference them.
3. **Where it lives:** table of binary, config, systemd units, runtime sockets, logs; tell students to verify with `dpkg -L <package>`.
4. **Who updates it:** separate userspace package (apt), Pi kernel package (apt / rpi-update), firmware packages (apt), bootloader (rpi-eeprom).
5. **CLI tools:** command | what students see table, with the real interface names.
6. **Pictorial guide:** layered stack diagram, top = tools you type, bottom = the air; tag each layer with its question number; add an "Updated by" column; also give an ASCII version for on-screen overlays.
7. **Protocol close-up** when relevant (e.g. the 4-way handshake as a sequence diagram).
8. **On-camera demo:** numbered steps with exact commands, plus ALFA hardware notes.

## Style rules

- Check current facts (package versions, OS defaults) before stating them.
- Short sentences; numbers and paths over adjectives; no filler sections.
- Use `wpa_cli` to look and `nmcli` to change, so NetworkManager doesn't undo edits.
- Flag demo steps that drop the Starlink link or the hotspot; SSH in over the hotspot and run them inside tmux.
- Only capture traffic on your own network. Never publish passphrases, private keys or endpoints.

## Reference material

See the repository's `lessons/`, `reference/` and `scripts/router-report.sh`.

# Pi 5 travel router — command reference

Interface roles on this build: **`wlan0` (onboard, phy0, brcmfmac)** = upstream client to Starlink (NetworkManager profile `STARLINK` + wpa_supplicant). **`wlan1` (ALFA, phy1, rtw88_8821au)** = hotspot AP RPI-PROTO-WIFI (hostapd, 192.168.50.1, 2.4 GHz ch 6, WPA2/WPA3 transition). Also running: Pi-hole (DNS + DHCP), nftables (VPN kill switch), WireGuard (`wg0`).

Confirm before running anything: `iw dev` and `nmcli dev status`.

| Command | Purpose |
| --- | --- |
| `iw dev` | Map phyX to interfaces, type, channel |
| `iw phy phy1 info` | ALFA capabilities: AP / monitor modes, ciphers |
| `iw dev wlan0 link` | Current upstream link: SSID, signal, bitrate |
| `iw dev wlan1 station dump` | Hotspot clients and their stats |
| `iw reg get` | Regulatory domain (country code) |
| `nmcli dev status` | Which interfaces NetworkManager manages |
| `grep -r unmanaged /etc/NetworkManager/` | Confirm NetworkManager is kept off the ALFA (by MAC) |
| `sudo wpa_cli -i wlan0 status` | `key_mgmt`, `wpa_state=COMPLETED`, BSSID |
| `sudo wpa_cli -i wlan0 scan` / `scan_results` | Nearby APs with `[WPA2-PSK-CCMP]` / `[SAE]` flags |
| `sudo wpa_cli -i wlan0 signal_poll` | RSSI, link speed, frequency |
| `journalctl -fu wpa_supplicant` | Live supplicant log (watch the handshake) |
| `wpa_supplicant -v ; apt policy wpasupplicant` | Version and source repo |
| `systemctl status hostapd` | AP daemon health |
| `sudo hostapd_cli -i wlan1 all_sta` | Hotspot clients as hostapd sees them |
| `sudo nft list ruleset` | Firewall and NAT rules |
| `sudo wg show` | WireGuard peers (public keys only) |
| `pihole status` | Pi-hole DNS state |
| `sudo ss -tulpn \| grep -E ':(53\|67)\b'` | Who owns the DNS and DHCP ports |

## Gotchas

- Old Pi tutorials that edit `/etc/wpa_supplicant/wpa_supplicant.conf` don't apply to Bookworm / Trixie: NetworkManager owns Wi-Fi.
- If NetworkManager ever manages `wlan1`, it may start wpa_supplicant there and fight hostapd: keep the `unmanaged-devices=mac:...` line.
- Monitor mode on the ALFA takes the hotspot down: `systemctl stop hostapd` first; restore with `set type managed` + `systemctl start hostapd`.
- Firewall = kill switch: hotspot traffic may leave only via `wg0`; `wlan1` -> `wlan0` hits the empty `direct_access` chain and the drop policy. IPv6 forwarding is off.
- SAE / PMF support comes from the driver: if `iw phy phy0 info` (client) or `iw phy phy1 info` (AP) doesn't list it, no wpa_supplicant setting can add it.
- Never post hostapd passphrases, WireGuard private keys or endpoints. Use [`scripts/router-report.sh`](../scripts/router-report.sh), which redacts them.

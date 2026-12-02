# Pi 5 travel router — command reference

Interface roles on this build: **`wlan1` (ALFA, phy1)** = upstream client to Starlink (NetworkManager + wpa_supplicant). **`wlan0` (onboard)** = hotspot AP (hostapd, 192.168.50.1). Also running: Pi-hole, nftables, WireGuard.

Confirm before running anything: `iw dev` and `nmcli dev status`.

| Command | Purpose |
| --- | --- |
| `iw dev` | Map phyX to interfaces, type, channel |
| `iw phy phy1 info` | ALFA capabilities: AP / monitor modes, ciphers |
| `iw dev wlan1 link` | Current upstream link: SSID, signal, bitrate |
| `iw dev wlan0 station dump` | Hotspot clients and their stats |
| `iw reg get` | Regulatory domain (country code) |
| `nmcli dev status` | Which interfaces NetworkManager manages |
| `nmcli dev set wlan0 managed no` | Keep NetworkManager off the hostapd AP |
| `sudo wpa_cli -i wlan1 status` | `key_mgmt`, `wpa_state=COMPLETED`, BSSID |
| `sudo wpa_cli -i wlan1 scan` / `scan_results` | Nearby APs with `[WPA2-PSK-CCMP]` / `[SAE]` flags |
| `sudo wpa_cli -i wlan1 signal_poll` | RSSI, link speed, frequency |
| `journalctl -fu wpa_supplicant` | Live supplicant log (watch the handshake) |
| `wpa_supplicant -v ; apt policy wpasupplicant` | Version and source repo |
| `systemctl status hostapd` | AP daemon health |
| `sudo nft list ruleset` | Firewall and NAT rules |
| `sudo wg show` | WireGuard peers (public keys only) |
| `pihole status` | Pi-hole DNS state |
| `sudo ss -tulpn \| grep -E ':(53\|67)\b'` | Who owns the DNS and DHCP ports |

## Gotchas

- Old Pi tutorials that edit `/etc/wpa_supplicant/wpa_supplicant.conf` don't apply to Bookworm / Trixie: NetworkManager owns Wi-Fi.
- If NetworkManager manages `wlan0`, it may start wpa_supplicant there and fight hostapd.
- Monitor mode on the ALFA drops the Starlink uplink: set it unmanaged first; restore with `set type managed` + `managed yes`.
- SAE / PMF support comes from the driver: if `iw phy phy1 info` doesn't list it, no wpa_supplicant setting can add it.
- Never post hostapd passphrases, WireGuard private keys or endpoints. Use [`scripts/router-report.sh`](../scripts/router-report.sh), which redacts them.

# iw vs wpa_supplicant

`iw` is a separate command-line tool, and wpa_supplicant doesn't use it. They are siblings: both talk to the same kernel interface, **nl80211**, each one on its own through `libnl`.

```
   iw (you type it)          wpa_supplicant (daemon)
          \                        /
           \   nl80211 (netlink)  /
            v                    v
        Linux kernel: cfg80211 / mac80211
                    |
          driver (rtw88_8821au, brcmfmac)
```

## What iw is

- The standard CLI for viewing and configuring wireless devices through nl80211. On Debian it comes from the `iw` package (`/usr/sbin/iw`).
- It replaced the old `iwconfig`, which used the obsolete "Wireless Extensions" interface. Many old tutorials still show `iwconfig`.
- It works at the radio level: interfaces, modes, channels, scans, link info and hardware capabilities.

## What iw can't do

- No WPA2 or WPA3 authentication: no 4-way handshake, no SAE, no key management. It can only join open networks.
- That gap is why wpa_supplicant (client side) and hostapd (AP side) exist.

## Commands worth showing

| Command | Shows |
| --- | --- |
| `iw dev` | Each `phyX` and its interfaces (`phy0` -> `wlan0` managed, `phy1` -> `wlan1` AP), type, channel, tx power |
| `iw phy phy1 info` | ALFA capabilities: supported modes (AP, monitor), bands, ciphers |
| `iw dev wlan0 link` | Current upstream connection: SSID, signal, bitrate |
| `iw dev wlan1 station dump` | Per-peer stats (your hotspot clients on `wlan1`) |
| `sudo iw dev wlan0 scan` | Raw scan results, including RSN/security details |
| `iw reg get` | Regulatory domain (country code): limits channels and power |
| `sudo iw dev wlan1 set type monitor` | Switch modes (interface down first; on the ALFA this stops the hotspot) |

On-camera contrast: run `iw dev wlan0 link` and then `sudo wpa_cli -i wlan0 status` side by side. `iw` shows the radio link; `wpa_cli` adds the security layer (`key_mgmt=SAE`, `wpa_state=COMPLETED`).

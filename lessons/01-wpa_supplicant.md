# wpa_supplicant on Linux — Lesson Plan

Raspberry Pi 5 · Raspberry Pi OS Trixie 64-bit · ALFA AWUS036ACS · written 2026-12-02

## Lesson overview

Students leave knowing that wpa_supplicant is the userspace program that proves your Pi belongs on a protected Wi-Fi network, where it sits between the tools they type and the kernel driver, and how to inspect it live on a Pi 5.

- **Series slot:** Wi-Fi on Pi 5 / Trixie. This lesson fits after lesson one (adapters, chips, drivers) and before the WPA3 / SAE lesson, because SAE is negotiated by wpa_supplicant.
- **Lab:** Raspberry Pi 5, Raspberry Pi OS Trixie 64-bit (Debian 13), kernel 6.18 (rpi-2712). Onboard `wlan0` (brcmfmac) is the upstream client to Starlink (SSID MyMini, 5 GHz), so this is where wpa_supplicant runs, driven by NetworkManager. The ALFA AWUS036ACS (`phy1` / `wlan1`, in-kernel rtw88 8821au driver) is the access point: hostapd runs the RPI-PROTO-WIFI hotspot on it (2.4 GHz channel 6, WPA2/WPA3 transition mode, 192.168.50.1).
- **One-sentence hook for the video:** "Your driver moves the radio frames. wpa_supplicant decides whether you're allowed to send them."
- **Running order:** Q1 what it is, Q2 why it matters, Q3 what it does, Q4 who talks to it, then where it lives (Q5), who updates it (Q6), the CLI (Q7), and a live demo.

![wpa_supplicant stack on a Pi 5](../diagrams/wpa_supplicant-stack.png)

## Q1 — What is wpa_supplicant?

wpa_supplicant is a userspace daemon that acts as the **supplicant**, the client side of IEEE 802.11i / 802.1X Wi-Fi security. It is open source (BSD license), written and maintained by Jouni Malinen, and its project home is [w1.fi](https://w1.fi/wpa_supplicant/).

- **"Supplicant"** is the 802.1X term for the device asking to join. The access point (or hostapd) is the **authenticator**. An enterprise RADIUS server is the **authentication server**.
- It is **not** a kernel module and **not** a driver. It is an ordinary program running as root that talks to the kernel.
- Despite the name, it handles far more than WPA: WPA2, WPA3-SAE, OWE, 802.1X/EAP, WPS, Wi-Fi Direct (P2P) and mesh.
- On Debian Trixie the package is `wpasupplicant`, version 2:2.10-24 ([Debian packages](https://packages.debian.org/trixie/arm64/wpasupplicant)). The same source package builds `hostapd`.

## Q2 — Why it matters in Wi-Fi communications

Without wpa_supplicant, a Linux client can only join **open** networks. Every protected network needs a program to prove the password or certificate and to set up the encryption keys. The kernel deliberately leaves that job to userspace.

- **Gatekeeper:** the driver may associate with the AP, but the AP blocks all data (DHCP, ping, everything) until the 4-way handshake that wpa_supplicant runs succeeds.
- **Key owner:** it derives the session keys (PTK for unicast, GTK for broadcast) and hands them to the driver, which encrypts every frame with them.
- **Security level:** which protocols you can use (WPA2 vs WPA3-SAE, PMF/802.11w) depends on the wpa_supplicant build *and* on the driver. This is the link to the next WPA3 lesson.
- **Everyday reliability:** roaming between APs, reconnecting after a drop and rekeying are all its job. Most "my Wi-Fi keeps dropping" logs are wpa_supplicant logs.

## Q3 — What it does: one connection, start to finish

Teach its functions as the life of a single connection. Each step is something students can watch in `wpa_cli` or the journal.

1. **Scan:** asks the kernel (over nl80211) to scan, then reads back the list of BSSIDs, channels, signal levels and security flags.
2. **Select a network:** matches the scan results against its configured networks (SSID, priority, security type).
3. **Authenticate and associate:** tells the driver to join. For WPA3 it first runs the SAE "Dragonfly" exchange itself.
4. **4-way handshake:** exchanges EAPOL-Key frames with the AP and proves both sides know the PMK without sending the password.
5. **Install keys:** pushes PTK and GTK into the driver. The link is now `COMPLETED` and the interface can carry data.
6. **Hand off to IP:** wpa_supplicant stops at Layer 2. NetworkManager (or dhcpcd / systemd-networkd) then gets an IP address.
7. **Maintain:** rekeying, PMKSA caching, background scans, roaming to a better AP, and reconnecting after a drop.

Extra jobs worth one sentence each in the video: 802.1X/EAP for enterprise and eduroam (PEAP, TTLS, TLS), WPS push-button, Wi-Fi Direct (P2P), mesh, and a basic AP mode that NetworkManager uses for its built-in hotspot.

### The 4-way handshake (step 4, up close)

![4-way handshake](../diagrams/4-way-handshake.png)

Each side proves it holds the same PMK by signing messages with a MIC; the password never goes over the air. Messages 1 and 3 come from the AP, and messages 2 and 4 come from wpa_supplicant. In `journalctl -fu wpa_supplicant` the end of message 4 shows as "WPA: Key negotiation completed".

```
 wpa_supplicant (wlan0)                         Access point (Starlink)
        |   both already hold the PMK (PBKDF2 or SAE)   |
        | <------------- 1: ANonce -------------------- |
  derive PTK                                            |
        | -------------- 2: SNonce + MIC -------------> |
        |                                         derive PTK, check MIC
        | <------------- 3: GTK (encrypted) + MIC ----- |
  check MIC, install PTK + GTK                          |
        | -------------- 4: ACK + MIC ----------------> |
        |                                          install PTK
        |====== port open: data encrypted (CCMP) ======|
```

## Q4 — Who talks to wpa_supplicant, and how

wpa_supplicant has three doors: one **up** to managers and tools, one **down** to the kernel, and one **out** over the air to the AP.

| Talks to it | Channel / protocol | Direction | On your Pi 5 |
| --- | --- | --- | --- |
| NetworkManager (`nmcli`, `nmtui`, desktop Wi-Fi menu) | D-Bus API `fi.w1.wpa_supplicant1` | Up | Yes. This is how Trixie drives `wlan0`, the onboard upstream to Starlink (profile `STARLINK`) |
| `wpa_cli`, `wpa_gui` | UNIX control socket in `/run/wpa_supplicant/` | Up | Yes: the daemon is started with `-O DIR=/run/wpa_supplicant` |
| systemd | `wpa_supplicant.service` (D-Bus activated) or `wpa_supplicant@wlan0.service` | Up | One instance: `wpa_supplicant -u -s -O DIR=/run/wpa_supplicant GROUP=netdev` (`-u` = D-Bus control for NetworkManager) |
| dhcpcd, systemd-networkd, ifupdown | Run alongside it; they handle IP after Layer 2 is up | Up | Older Pi OS (Bullseye) used dhcpcd + wpa_supplicant |
| Linux kernel: cfg80211 / mac80211 | **nl80211** over generic netlink (`libnl`) | Down | Scan, connect, set keys, set mode |
| Wi-Fi driver | Via cfg80211: `brcmfmac` (onboard, `wlan0`) or `rtw88_8821au` (ALFA, `wlan1`) | Down | Firmware runs below the driver |
| Access point (or hostapd) | **EAPOL** (802.1X / 802.11i) frames, SAE frames | Out | Starlink router is the AP for `wlan0`; hostapd on `wlan1` (the ALFA) is wpa_supplicant's mirror image for your hotspot clients |
| RADIUS server (enterprise only) | EAP carried inside EAPOL, relayed by the AP | Out | Not in this lab |

Teaching point: `iw` also speaks nl80211 to the same kernel, so `iw` and wpa_supplicant are peers, not parent and child. `iw` can't do WPA2/WPA3 authentication; that is why wpa_supplicant exists. See [iw vs wpa_supplicant](02-iw-vs-wpa_supplicant.md).

## Q5 — Where it lives in the filesystem

The program is `/usr/sbin/wpa_supplicant`. Trixie uses merged-/usr, so `/sbin/wpa_supplicant` points to the same file. Have students confirm every path below on their own Pi with `dpkg -L wpasupplicant`.

| What | Path on Trixie | Note |
| --- | --- | --- |
| Daemon binary | `/usr/sbin/wpa_supplicant` | `which wpa_supplicant` |
| CLI tools | `wpa_cli`, `wpa_passphrase` (same package) | `dpkg -L wpasupplicant \| grep bin` |
| systemd units | `/usr/lib/systemd/system/wpa_supplicant.service`, `wpa_supplicant@.service` | `@` = one instance per interface |
| D-Bus activation | `/usr/share/dbus-1/system-services/fi.w1.wpa_supplicant1.service` | Lets NetworkManager start it on demand |
| Classic config | `/etc/wpa_supplicant/wpa_supplicant.conf` (or `wpa_supplicant-wlan0.conf`) | Used only when you run it standalone |
| NetworkManager Wi-Fi profiles | `/etc/NetworkManager/system-connections/*.nmconnection` | What Trixie actually uses |
| Runtime control sockets | `/run/wpa_supplicant/<iface>` | Exists only if a ctrl interface is enabled |
| Example configs | `/usr/share/doc/wpasupplicant/examples/` | Good on-screen reference |
| Logs | `journalctl -u wpa_supplicant` | Plus `journalctl -u NetworkManager` |

Key idea for students: under NetworkManager there is **no** `wpa_supplicant.conf` in use. NetworkManager reads its `.nmconnection` file and pushes the network to wpa_supplicant over D-Bus. Old Pi tutorials that edit `wpa_supplicant.conf` don't apply to Bookworm or Trixie.

## Q6 — Who updates it: apt, not the kernel or Pi firmware

wpa_supplicant is updated only through **apt**, as the Debian package `wpasupplicant`. The mainline kernel doesn't ship it, and neither do the Raspberry Pi firmware, `rpi-update` or `rpi-eeprom`. Three layers, three separate update paths:

| Layer | What it is | Package / source | Updated by |
| --- | --- | --- | --- |
| wpa_supplicant (userspace) | The supplicant daemon + `wpa_cli` | `wpasupplicant` from Debian trixie (and trixie-security) | `sudo apt update && sudo apt full-upgrade` |
| Kernel: cfg80211, mac80211, nl80211, drivers | `brcmfmac` (onboard), `rtw88_8821au` (ALFA) | Raspberry Pi kernel package for the Pi 5 from archive.raspberrypi.com (Pi's own kernel tree, which tracks mainline) | `apt full-upgrade` (or `rpi-update` for test kernels) |
| Wi-Fi chip firmware | Blobs the driver loads into the radio, under `/lib/firmware/` | Broadcom/Cypress firmware package for onboard; Realtek firmware package for the ALFA | `apt full-upgrade` |
| Bootloader EEPROM | Pi 5 boot firmware | `rpi-eeprom` | Not related to Wi-Fi auth |

Why Trixie stays on 2.10: Debian stable freezes versions. Trixie ships `2:2.10-24` and gets security fixes backported, even though upstream has since released 2.11 and 2.12 ([Debian tracker](https://tracker.debian.org/pkg/wpa)). Show it on camera with `apt policy wpasupplicant` and `wpa_supplicant -v`.

Who maintains it: see [reference/who-maintains-wpa_supplicant.md](../reference/who-maintains-wpa_supplicant.md).

## Q7 — The CLI tool: wpa_cli

`wpa_cli` is the command-line client that talks to wpa_supplicant directly over its control socket. On Trixie, use it to **look**; use `nmcli` to **change** things, or NetworkManager will undo your edits.

| Command | What students see |
| --- | --- |
| `sudo wpa_cli -i wlan0 status` | SSID, BSSID, frequency, `key_mgmt` (WPA2-PSK / SAE), `wpa_state=COMPLETED`, IP |
| `sudo wpa_cli -i wlan0 scan` then `scan_results` | Every nearby AP with flags such as `[WPA2-PSK-CCMP]` or `[SAE]` |
| `sudo wpa_cli -i wlan0 signal_poll` | RSSI, link speed, noise, frequency |
| `sudo wpa_cli -i wlan0 list_networks` | Networks wpa_supplicant currently knows about (pushed by NetworkManager) |
| `sudo wpa_cli interface` | Which interfaces it is managing (should be `wlan0` only, not the AP on `wlan1`) |
| `sudo wpa_cli` (no args) | Interactive mode with live `<3>CTRL-EVENT-...` messages: great on camera |
| `sudo wpa_cli -i wlan0 log_level debug` | Turns up logging for `journalctl -fu wpa_supplicant` |
| `sudo hostapd_cli -i wlan1 status` / `all_sta` | The AP side's twin of `wpa_cli`: hotspot state, and every connected client with its flags |

Two companion tools:

- `wpa_passphrase "SSID" "password"` prints a `network={}` block with the 256-bit PSK. It shows students that WPA2-PSK turns the passphrase into a key with PBKDF2 (4096 rounds, the SSID as salt).
- `nmcli` is the NetworkManager front end. `nmcli dev wifi list`, `nmcli dev status` and `nmcli con show` are the everyday Trixie commands.

If `wpa_cli` reports it can't connect, the daemon was started without a control socket. Show `systemctl cat wpa_supplicant` and look for the `-O` option that creates `/run/wpa_supplicant`.

## Pictorial guide for students

Walk students down this stack in the video. Each layer is tagged with the lesson question it answers, and the right column answers "who updates it" (Q6).

![wpa_supplicant stack on a Pi 5](../diagrams/wpa_supplicant-stack.png)

The one thing to remember: only the highlighted box is wpa_supplicant. Everything above it gives it orders; everything below it is the kernel, driver and firmware it gives orders to.

Text version for an on-screen slide or terminal overlay: [diagrams/stack-ascii.txt](../diagrams/stack-ascii.txt).

## On-camera demo and ALFA notes

The demo proves the diagram: one interface is run by wpa_supplicant, the other is not, and the handshake is visible. Run it inside tmux (see [reference/tmux.md](../reference/tmux.md)).

1. **Who's managing what:** `nmcli dev status` shows `wlan0` connected (`STARLINK`) and `wlan1` unmanaged. `iw dev` shows `phy0`/`wlan0` as `type managed` and `phy1`/`wlan1` as `type AP`. `ps -ef | grep -E 'wpa_supplicant|hostapd'` shows one wpa_supplicant (D-Bus mode) and hostapd running `/etc/hostapd/hostapd.conf`.
2. **Version and package:** `wpa_supplicant -v`, `apt policy wpasupplicant`, `dpkg -L wpasupplicant | grep bin`.
3. **Live state, both sides:** `sudo wpa_cli -i wlan0 status` (point out `key_mgmt` and `wpa_state=COMPLETED`), then `sudo hostapd_cli -i wlan1 all_sta` to show the hotspot clients that hostapd authenticated.
4. **Scan:** `sudo wpa_cli -i wlan0 scan` then `scan_results`. Point at the `[SAE]` flags as the teaser for the WPA3 lesson.
5. **Watch a reconnect:** inside tmux, run `journalctl -fu wpa_supplicant` in one pane and `nmcli con down STARLINK && nmcli con up STARLINK` in the other. Narrate SCAN, Trying to associate, WPA: Key negotiation completed, CTRL-EVENT-CONNECTED. SSH in over the RPI-PROTO-WIFI hotspot: it stays up while the Starlink link bounces.
6. **See the handshake from the AP side (optional):** run `journalctl -fu hostapd` and join the hotspot from a phone; hostapd logs the client's association and the completed pairwise key handshake. A packet capture of the EAPOL frames needs a spare monitor-mode adapter: the ALFA is busy as the AP, and the onboard chip has no monitor mode on the stock driver. Use only your own network.

Interface notes:

- **Upstream client (onboard `wlan0`):** NetworkManager manages it (profile `STARLINK`) and starts wpa_supplicant on it. This is the interface every `wpa_cli` command in this lesson targets.
- **AP on the ALFA (`phy1` / `wlan1`):** hostapd, not wpa_supplicant, is the authenticator there. NetworkManager is kept off it by MAC address (`unmanaged-devices=mac:<ALFA MAC>`), which keeps working even if interface names swap.
- **Your hotspot is already WPA3-ready:** `wpa_key_mgmt=WPA-PSK SAE` (WPA2/WPA3 transition), `ieee80211w=1` (PMF optional; WPA3 clients use it), `sae_pwe=2` (both SAE password-element methods), `rsn_pairwise=CCMP`, 2.4 GHz channel 6.
- **Monitor mode on the ALFA takes the hotspot down:** `sudo systemctl stop hostapd`, then `sudo ip link set wlan1 down`, `sudo iw dev wlan1 set type monitor`, `sudo ip link set wlan1 up`. To restore, set type `managed` again and `sudo systemctl start hostapd`.
- **Capabilities come from the driver, not wpa_supplicant:** `iw phy phy1 info` shows the ALFA's supported modes (AP, monitor) and ciphers; `iw phy phy0 info` shows the onboard chip's. If SAE or PMF isn't supported there, no wpa_supplicant or hostapd setting can add it.

## Sources

- [wpa_supplicant project home (w1.fi)](https://w1.fi/wpa_supplicant/)
- [Debian package: wpasupplicant in trixie](https://packages.debian.org/trixie/arm64/wpasupplicant)
- [Debian package tracker: wpa](https://tracker.debian.org/pkg/wpa)

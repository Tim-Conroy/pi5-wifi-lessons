# Who maintains wpa_supplicant?

Three groups are involved, and on a 64-bit Pi 5 the Raspberry Pi engineers usually aren't one of them.

1. **Upstream author and maintainer: Jouni Malinen.** wpa_supplicant and hostapd come from one project, "hostap" ([w1.fi](https://w1.fi/wpa_supplicant/)), BSD-licensed, copyright Jouni Malinen and contributors since 2003. He announces releases on the hostap mailing list. Johannes Berg (Linux wireless-stack maintainer) is among the largest contributors.
2. **Debian packages it.** The Trixie package is built by Debian volunteers: source package `wpa`, maintained by "Debian wpasupplicant Maintainers" with Andrej Shadura as uploader ([tracker](https://tracker.debian.org/pkg/wpa)). Debian picks the version (2.10 on Trixie), adds patches and backports security fixes.
3. **Raspberry Pi engineers** normally don't touch wpa_supplicant. Their work is the layers below and around it: the Pi kernel (including the onboard `brcmfmac` driver), the onboard Wi-Fi firmware, and Raspberry Pi OS defaults such as NetworkManager.

## Check it on your own Pi

```bash
apt policy wpasupplicant
```

- Served from **deb.debian.org** -> plain Debian build.
- Served from **archive.raspberrypi.com**, or a version containing `+rpt` / `+rpi` -> the Pi team rebuilt or patched it.

#!/usr/bin/env bash
# router-report.sh - collect the Pi 5 travel-router setup into ~/router-report.txt
# Read-only. Redacts Wi-Fi passphrases, WireGuard keys/endpoints and the client MAC/IP.
# wlan0 = upstream client (wpa_supplicant), wlan1 = hotspot AP (hostapd).
# Always skim the output before sharing it.

OUT="${1:-$HOME/router-report.txt}"
{
echo "=== SYSTEM ==="; cat /proc/device-tree/model; echo; grep PRETTY /etc/os-release; uname -r
echo "=== INTERFACES ==="; ip -br link; ip -br addr; iw dev
echo "=== DRIVERS ==="
for i in /sys/class/net/wl*; do
  echo "$(basename "$i"): $(basename "$(readlink "$i/device/driver")")"
done
lsusb
echo "=== ROUTES ==="; ip route; ip rule
echo "=== NETWORKMANAGER ==="; nmcli dev status
nmcli -f NAME,TYPE,DEVICE,AUTOCONNECT con show
grep -rh unmanaged /etc/NetworkManager/ 2>/dev/null
echo "=== WPA_SUPPLICANT ==="; ps -ef | grep -E '[w]pa_supplicant|[h]ostapd'
sudo wpa_cli -i wlan0 status | grep -vE 'address|ip_address'
echo "=== HOSTAPD ==="; systemctl is-active hostapd
sudo hostapd_cli -i wlan1 status 2>/dev/null | grep -E '^(state|channel|ssid\[0\]|num_sta\[0\])='
sudo grep -vE '^\s*(#|$)' /etc/hostapd/hostapd.conf \
  | sed -E 's/^(wpa_passphrase|sae_password)=.*/\1=REDACTED/'
echo "=== PI-HOLE / DNS / DHCP ==="; pihole status 2>/dev/null; pihole -v 2>/dev/null
sudo ss -tulpn | grep -E ':(53|67|547|51820)\b'
echo "=== FORWARDING ==="; sysctl net.ipv4.ip_forward net.ipv6.conf.all.forwarding
echo "=== NFTABLES ==="; sudo nft list ruleset
echo "=== WIREGUARD ==="; sudo wg show | sed -E 's/(endpoint: ).*/\1REDACTED/'
sudo sed -E 's/^(PrivateKey|PresharedKey).*/\1 = REDACTED/; s/^(Endpoint).*/\1 = REDACTED/' \
  /etc/wireguard/*.conf
echo "=== PACKAGES ==="
dpkg -l hostapd wpasupplicant network-manager nftables wireguard-tools 2>/dev/null | grep ^ii
echo "=== RUNNING SERVICES ==="
systemctl list-units --type=service --state=running --no-pager --no-legend | awk '{print $1}'
} > "$OUT" 2>&1
echo "Saved to $OUT"

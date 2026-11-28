#!/usr/bin/env bash
# Manual restore after IPS mode: remove NFQUEUE rules and set the ICMP rule
# back to alert. Use this if ips-on.sh was killed without its cleanup.
# Usage: sudo ./ips-off.sh
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
  echo "Run with sudo." >&2
  exit 1
fi

iptables -F
sed -i '/sid:1000002;/s/^drop/alert/' /etc/snort/rules/local.rules

echo "[*] Restored. Current ICMP rule:"
grep 'sid:1000002;' /etc/snort/rules/local.rules

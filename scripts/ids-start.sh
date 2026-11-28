#!/usr/bin/env bash
# Run Snort as a passive IDS on the lab interface. Alerts print to the console.
# Usage: sudo ./ids-start.sh [interface]
set -euo pipefail

IFACE="${1:-ens33}"
RULES=/etc/snort/rules/local.rules

if [[ $EUID -ne 0 ]]; then
  echo "Run with sudo." >&2
  exit 1
fi

# Make sure we are not still in IPS mode from an earlier run.
if grep -q '^drop .*sid:1000002;' "$RULES"; then
  echo "[!] sid:1000002 is set to drop; switching it back to alert."
  sed -i '/sid:1000002;/s/^drop/alert/' "$RULES"
fi
if iptables -S | grep -q NFQUEUE; then
  echo "[!] NFQUEUE rules found; flushing iptables."
  iptables -F
fi

echo "[*] Snort IDS on $IFACE - press Ctrl+C to stop."
exec snort -A console -q -c /etc/snort/snort.conf -i "$IFACE"

#!/usr/bin/env bash
# Switch Snort to inline IPS mode: the ICMP rule drops, and all non-loopback
# traffic is queued to Snort via NFQUEUE. Ctrl+C restores normal traffic.
# Usage: sudo ./ips-on.sh
set -euo pipefail

RULES=/etc/snort/rules/local.rules

if [[ $EUID -ne 0 ]]; then
  echo "Run with sudo." >&2
  exit 1
fi

restore() {
  echo
  echo "[*] Restoring: flushing iptables and setting sid:1000002 back to alert."
  iptables -F
  sed -i '/sid:1000002;/s/^drop/alert/' "$RULES"
}
trap restore EXIT

sed -i '/sid:1000002;/s/^alert/drop/' "$RULES"

# "! -i lo" / "! -o lo" keep the server's own loopback traffic out of the
# queue, which avoids a flood of BAD-TRAFFIC 527/528 false positives.
# --queue-bypass lets packets through if Snort is not attached to the queue.
iptables -I INPUT  ! -i lo -j NFQUEUE --queue-num 0 --queue-bypass
iptables -I OUTPUT ! -o lo -j NFQUEUE --queue-num 0 --queue-bypass

echo "[*] Snort IPS (inline, NFQUEUE 0) - ping from Kali should now show 100% loss."
echo "[*] Press Ctrl+C to stop and restore."
snort -Q --daq nfq --daq-var queue=0 -A console -q -c /etc/snort/snort.conf || true

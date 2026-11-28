# Troubleshooting log

Problems hit while building and demonstrating the lab, and how each was fixed.

| Symptom | Cause | Fix |
|---|---|---|
| Windows agent MSI rolls back; `WazuhSvc` not found | MSI error **1603**, root cause **1925**: installer run without admin rights | Re-run the install from an **Administrator** PowerShell |
| After a reboot, agents stay Disconnected; nothing listening on 1514 | Wazuh manager started only partly (`wazuh-remoted` not running) | `sudo systemctl restart wazuh-manager` |
| sfPortscan enabled but never logs | Ubuntu's Snort package has no `preproc_rules`, so no gid 122 rules exist | Add a `gid:122; sid:1` rule to `local.rules` |
| `nmap -sn 192.168.19.0/24` produces no ICMP alerts | On a local subnet nmap discovers hosts with ARP, not ICMP | Use `nmap -sn -PE --disable-arp-ping` |
| `snort ... \| tee` shows nothing until Snort exits | Output is buffered when piped | Run Snort with `-A console` directly in its own terminal |
| IPS mode: pings still get through (0% loss) | `snort -Q` mistyped (e.g. `--daf` for `--daq`), so Snort printed its help and exited; with `--queue-bypass` packets pass when nobody reads the queue | Retype the command carefully; Snort must sit silently with no prompt |
| IPS mode: console flooded with `[1:527]` / `[1:528]` BAD-TRAFFIC | Inline Snort also sees the server's own 127.0.0.1 traffic | Exclude loopback: `iptables -I INPUT ! -i lo ...` / `-I OUTPUT ! -o lo ...` (as in `ips-on.sh`) |
| IDS demo blocks pings unexpectedly | Rule left on `drop` from an earlier IPS run | `grep 1000002 local.rules` before every demo; restore with `s/^drop/alert/` |
| Windows Wazuh alerts bury the Kali FIM alert in `tail -f` | Windows forwards a steady stream of Security events | `grep` for the file name instead of tailing the whole log |
| PowerShell SSH window freezes, title shows "Select" | Clicking inside the console enters QuickEdit select mode, which pauses output | Press Esc; avoid clicking inside a window while Snort runs |
| Wazuh dashboard not available | Indexer + dashboard need ~8 GB RAM; the sensor VM had 2 GB | Alerts read from `alerts.log`. For a dashboard, run the all-in-one installer on a larger host (e.g. an 8 GB cloud VM) |

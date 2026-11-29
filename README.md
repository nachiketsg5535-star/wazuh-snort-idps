# Wazuh-Managed 3-Machine IDPS (Snort + Wazuh)

A layered **Intrusion Detection and Prevention System** built across three machines in an isolated VMware lab:

- **Snort 2.9** guards the **network**: signature detection in IDS mode, and inline blocking in IPS mode (NFQUEUE).
- **Wazuh 4.14** guards the **hosts**: File Integrity Monitoring (FIM), rootcheck and Windows event-log collection from agents, all reported to one central manager.

Built and demonstrated live as the IA2 (Internal Assessment 2) project for the *Intrusion Detection and Prevention System* course, Department of Computer Engineering, Ramrao Adik Institute of Technology.

---

## Architecture

```
                 VMnet1 host-only network  (192.168.19.0/24 = Snort HOME_NET)
   ┌──────────────────────┐    ┌───────────────────────────┐    ┌──────────────────────┐
   │ Windows host         │    │ Ubuntu Server "snort-lab" │    │ Kali Linux           │
   │ 192.168.19.1         │    │ 192.168.19.131            │    │ 192.168.19.128       │
   │ VMware + analyst     │    │ Snort sensor (ens33)      │    │ Attacker (nmap/ping) │
   │ console              │    │ Wazuh manager 4.14.7      │    │ Wazuh agent 001      │
   │ Wazuh agent 003      │    │ (agent 000)               │    │                      │
   └──────────────────────┘    └───────────────────────────┘    └──────────────────────┘
```

| Machine | Role | Lab IP | Software |
|---|---|---|---|
| Windows host | Management console, monitored endpoint | 192.168.19.1 | VMware Workstation, Wazuh agent (ID 003) |
| Ubuntu 24.04 (`snort-lab`) | Network sensor + central manager | 192.168.19.131 | Snort 2.9.20, Wazuh manager 4.14.7 |
| Kali Linux | Attacker + monitored endpoint | 192.168.19.128 | nmap, Wazuh agent 4.14.7 (ID 001) |

The host-only network keeps every attack inside the lab. A separate NAT adapter on Ubuntu and Kali is used only for package updates.

---

## What the lab demonstrates

| Layer | Capability | Trigger (from Kali) | Result |
|---|---|---|---|
| Wazuh | Central management | — | Agents 000, 001, 003 all **Active** |
| Wazuh | File Integrity Monitoring | create / modify / delete a file in `~/fim-test` | Rules 554 / 550 / 553, with old and new hashes |
| Wazuh | Rootcheck | known rootkit file name in `/tmp` | Rule 510 |
| Wazuh | Windows log collection | normal Windows activity | Security events (e.g. 4688) reach the manager |
| Snort IDS | ICMP detection | `ping` | `[1:1000002]` ICMP Echo Request Detected |
| Snort IDS | SYN port scan | `nmap -sS` | `[1:1000004]` + built-in portscan `[122:1:1]` |
| Snort IDS | XMAS scan | `nmap -sX` | `[1:1000006]` + built-in `[1:1228]` |
| Snort IDS | Ping sweep | `nmap -sn -PE --disable-arp-ping` | `[1:1000007]`, `[1:1000008]` |
| Snort IPS | Inline drop via NFQUEUE | `ping` | **100% packet loss** (blocked); 0% after restore |

---

## Screenshots

| | |
|---|---|
| ![All agents active](docs/screenshots/01-agents-active.jpg) **Wazuh:** agents 000, 001, 003 Active, alerts streaming into `alerts.log` | ![Windows agent running](docs/screenshots/07-windows-agent-running.jpg) **Windows agent:** `WazuhSvc` running from an elevated PowerShell |
| ![Windows events and ICMP](docs/screenshots/08-windows-events-icmp.jpg) **Wazuh + Snort:** Windows event from `windows-host`; ICMP alerts `[1:1000002]` | ![FIM alert](docs/screenshots/02-wazuh-fim-alert.jpg) **Wazuh FIM (live demo photo):** `demo.txt` added, then modified (old/new hashes) |
| ![IDS SYN](docs/screenshots/03-snort-ids-ping-syn.jpg) **Snort IDS:** SYN port scan, `[1:1000004]` | ![IDS XMAS](docs/screenshots/04-snort-ids-xmas.jpg) **Snort IDS:** XMAS scan caught by `[1:1000006]` + `[1:1228]` |
| ![IPS inline](docs/screenshots/05-snort-ips-inline.jpg) **Snort IPS:** nfq DAQ configured to inline, config validated | ![Ping blocked](docs/screenshots/06-ips-ping-blocked.jpg) **Result:** ping from Kali 100% loss (blocked), then 0% after restore |

---

## Repository layout

```
snort/
  local.rules              Custom Snort rules (SIDs 1000002–1000008, portscan gid 122)
  snort.conf.changes.md    The edits made to /etc/snort/snort.conf
wazuh/
  kali-agent-syscheck.xml  FIM block for the Kali agent's ossec.conf
  manager-notes.md         Manager configuration notes
scripts/
  ids-start.sh             Run Snort as a passive IDS on ens33
  ips-on.sh                Switch to inline IPS (drop rule + NFQUEUE); auto-restores on exit
  ips-off.sh               Manual restore (flush iptables, rule back to alert)
  demo-commands.md         Every command used in the live demo, in order
docs/
  setup.md                 Build steps for all three machines
  troubleshooting.md       Problems hit during the build and their fixes
  screenshots/             Photos from the live demo
```

---

## Quick start

On the Ubuntu sensor:

```bash
# 1. Install Snort and copy the rules
sudo apt install snort
sudo cp snort/local.rules /etc/snort/rules/local.rules
sudo snort -T -c /etc/snort/snort.conf          # validate

# 2. IDS mode (alerts only)
sudo bash scripts/ids-start.sh

# 3. IPS mode (blocks ICMP; Ctrl+C restores everything)
sudo bash scripts/ips-on.sh
```

Full build steps for the Wazuh manager and agents are in [`docs/setup.md`](docs/setup.md).

---

## Key lessons

- **IDS vs IPS is one rule keyword and one packet path.** Changing `alert` to `drop` does nothing until traffic is routed through Snort with NFQUEUE (`snort -Q --daq nfq`).
- **Inline mode sees everything, including loopback.** The built-in BAD-TRAFFIC rules 527/528 flooded the console with false positives from the server's own 127.0.0.1 traffic. Excluding `lo` from the NFQUEUE rules (`! -i lo`, `! -o lo`) tunes them out.
- **Defence in depth.** A scan missed at the wire is still visible on the host, and host tampering is invisible to a network sensor. Each layer covers the other's blind spot.

## Limitations

- The Wazuh **dashboard and indexer were not installed**: together they need about 8 GB RAM, more than the lab laptop could spare. Alerts were read directly from `/var/ossec/logs/alerts/alerts.log`.
- Snort and Wazuh run side by side; Snort alerts are not yet forwarded into Wazuh.

---

**Author:** Nachiket S G — B.Tech CSE (Cyber Security), Ramrao Adik Institute of Technology

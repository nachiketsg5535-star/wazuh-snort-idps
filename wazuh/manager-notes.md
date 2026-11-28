# Wazuh manager notes (snort-lab, 4.14.7)

The manager was installed **on its own** from the `packages.wazuh.com` 4.x apt repository, without the indexer and dashboard (the all-in-one stack needs about 8 GB RAM; the sensor VM had 2 GB).

## Changes to `/var/ossec/etc/ossec.conf`

- `<vulnerability-detection>` → disabled (it expects an indexer).
- `<indexer>` → disabled (no indexer installed).
- The installer auto-added a `<localfile>` for Snort's alert file with `log_format` set to `snort`; it was changed to `syslog`.

## Agents

| ID | Name | Platform | Enrolled with |
|---|---|---|---|
| 000 | snort-lab | Ubuntu (manager itself) | — |
| 001 | kali | Kali Linux | `WAZUH_MANAGER=192.168.19.131` |
| 003 | windows-host | Windows (host machine) | MSI, manager 192.168.19.131 |

Agents connect on **1514/tcp** (events) and enroll on **1515/tcp**.

## Useful commands

```bash
sudo systemctl restart wazuh-manager
sudo /var/ossec/bin/agent_control -l          # list agents and status
sudo /var/ossec/bin/agent_control -i 001      # details for one agent
sudo /var/ossec/bin/agent_control -r -u 001   # trigger a syscheck/rootcheck scan
sudo tail -f /var/ossec/logs/alerts/alerts.log
```

## Reading alerts without the dashboard

Every alert the dashboard would show is written to `/var/ossec/logs/alerts/alerts.log` (and `alerts.json`). Filter with `grep`, e.g.:

```bash
sudo grep -A 8 demo.txt /var/ossec/logs/alerts/alerts.log    # FIM event for one file
sudo grep -c windows-host /var/ossec/logs/alerts/alerts.log   # count of Windows alerts
```

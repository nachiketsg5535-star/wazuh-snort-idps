# Changes made to `/etc/snort/snort.conf`

Snort 2.9.20 installed from the Ubuntu 24.04 apt package. Only these edits were made to the stock file (line numbers are from that package and may differ in other versions).

| Line | Change | Why |
|---|---|---|
| ~65 | `ipvar HOME_NET 192.168.19.0/24` | Defend the host-only lab network |
| ~442 | Uncomment the `preprocessor sfportscan: ...` line | Enable the built-in portscan detector (gid 122) |
| ~590 | `include $RULE_PATH/local.rules` (already present) | Loads the custom rules in [`local.rules`](local.rules) |

## Other sensor settings

- The background `snort` service is **stopped and disabled**; Snort is run by hand so the mode (IDS or IPS) is explicit:
  ```bash
  sudo systemctl stop snort
  sudo systemctl disable snort
  ```
- Monitoring interface: `ens33` (VMnet1 host-only, 192.168.19.131).
- Always validate after editing:
  ```bash
  sudo snort -T -c /etc/snort/snort.conf
  # -> "Snort successfully validated the configuration!"
  ```

## Note on sfPortscan

The Ubuntu package has no `/etc/snort/preproc_rules/` directory and the `preprocessor.rules` include stays commented. With nothing defining gid 122 rules, sfPortscan loads but never logs. The single `gid:122` rule at the end of `local.rules` fixes that, and produces `[122:1:1] (portscan) TCP Portscan` alerts.

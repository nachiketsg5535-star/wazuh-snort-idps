# Build steps

## 1. Network (VMware Workstation)

- **VMnet1, host-only, 192.168.19.0/24** — the lab network. Every machine has an adapter here.
- A second **NAT** adapter on Ubuntu and Kali, for package downloads only.

| Machine | VMnet1 address |
|---|---|
| Windows host | 192.168.19.1 |
| Kali | 192.168.19.128 |
| Ubuntu `snort-lab` | 192.168.19.131 (`ens33`) |

## 2. Ubuntu sensor (`snort-lab`)

Ubuntu Server 24.04, 2 GB RAM, 2 vCPU, 30 GB disk.

### Snort

```bash
sudo apt update && sudo apt install -y snort
sudo systemctl stop snort && sudo systemctl disable snort
```
Apply the edits in [`../snort/snort.conf.changes.md`](../snort/snort.conf.changes.md), then:
```bash
sudo cp snort/local.rules /etc/snort/rules/local.rules
sudo snort -T -c /etc/snort/snort.conf
```

### Wazuh manager (no indexer / dashboard)

```bash
curl -s https://packages.wazuh.com/key/GPG-KEY-WAZUH | sudo gpg --dearmor -o /usr/share/keyrings/wazuh.gpg
echo "deb [signed-by=/usr/share/keyrings/wazuh.gpg] https://packages.wazuh.com/4.x/apt/ stable main" \
  | sudo tee /etc/apt/sources.list.d/wazuh.list
sudo apt update && sudo apt install -y wazuh-manager
```
Edit `/var/ossec/etc/ossec.conf` as described in [`../wazuh/manager-notes.md`](../wazuh/manager-notes.md), then:
```bash
sudo systemctl enable --now wazuh-manager
```

## 3. Kali agent (ID 001)

```bash
# add the same Wazuh apt repository as above, then:
sudo WAZUH_MANAGER="192.168.19.131" apt install -y wazuh-agent
mkdir -p ~/fim-test
```
Add the block from [`../wazuh/kali-agent-syscheck.xml`](../wazuh/kali-agent-syscheck.xml) inside `<syscheck>` in `/var/ossec/etc/ossec.conf`, then:
```bash
sudo systemctl enable --now wazuh-agent
```

## 4. Windows agent (ID 003)

From an **Administrator** PowerShell (a normal shell fails, see [troubleshooting](troubleshooting.md)):
```powershell
Invoke-WebRequest -Uri https://packages.wazuh.com/4.x/windows/wazuh-agent-4.14.7-1.msi -OutFile $env:TEMP\wazuh-agent.msi
msiexec.exe /i $env:TEMP\wazuh-agent.msi /q WAZUH_MANAGER="192.168.19.131" WAZUH_AGENT_NAME="windows-host"
Start-Service WazuhSvc
Get-Service WazuhSvc        # Running
```

## 5. Verify

On the sensor:
```bash
sudo /var/ossec/bin/agent_control -l
```
```
ID: 000, Name: snort-lab (server), IP: 127.0.0.1, Active/Local
ID: 001, Name: kali, IP: any, Active
ID: 003, Name: windows-host, IP: any, Active
```
Then follow [`../scripts/demo-commands.md`](../scripts/demo-commands.md).

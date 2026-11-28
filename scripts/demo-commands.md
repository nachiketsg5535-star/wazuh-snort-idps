# Live demo, in order

Two SSH sessions to the sensor (`ssh snortlab@192.168.19.131`) plus a terminal on Kali.

## 0. Bring-up and safety check (sensor)

```bash
sudo systemctl restart wazuh-manager
sudo /var/ossec/bin/agent_control -l                 # 000, 001, 003 Active
sudo iptables -F
grep 1000002 /etc/snort/rules/local.rules            # must start with "alert"
sudo snort -T -c /etc/snort/snort.conf               # "successfully validated"
```

## 1. Wazuh FIM (host layer)

Kali:
```bash
echo "IA2 demo" >> ~/fim-test/demo.txt
```
Sensor (after ~5 s):
```bash
sudo grep -A 8 demo.txt /var/ossec/logs/alerts/alerts.log
```
Expected: `File '/home/kali/fim-test/demo.txt' modified` (rule 550), with old and new size and hashes.

## 2. Snort IDS (network layer, detect)

Sensor:
```bash
sudo snort -A console -q -c /etc/snort/snort.conf -i ens33
```
Kali, one at a time:
```bash
ping -c 4 192.168.19.131                                  # [1:1000002]
sudo nmap -sS -p 1-100 192.168.19.131                     # [1:1000004], [122:1:1], [1:1000003]
sudo nmap -sX -p 1-100 192.168.19.131                     # [1:1000006] + [1:1228]
sudo nmap -sn -PE --disable-arp-ping 192.168.19.0/24      # [1:1000007], [1:1000008]
```
`-p 1-100` keeps the console readable. `--disable-arp-ping` is needed: on a local subnet nmap otherwise uses ARP and sends no ICMP.

Stop Snort with Ctrl+C.

## 3. Snort IPS (prevent)

Sensor:
```bash
sudo sed -i '/sid:1000002;/s/^alert/drop/' /etc/snort/rules/local.rules
sudo iptables -I INPUT  -j NFQUEUE --queue-num 0 --queue-bypass
sudo iptables -I OUTPUT -j NFQUEUE --queue-num 0 --queue-bypass
sudo snort -Q --daq nfq --daq-var queue=0 -A console -q -c /etc/snort/snort.conf
```
(or simply `sudo ./scripts/ips-on.sh`)

Kali:
```bash
ping -c 4 192.168.19.131          # 100% packet loss, [Drop] alerts on the sensor
```

## 4. Restore

Sensor (Ctrl+C first):
```bash
sudo iptables -F
sudo sed -i '/sid:1000002;/s/^drop/alert/' /etc/snort/rules/local.rules
```
Kali:
```bash
ping -c 4 192.168.19.131          # 0% loss - normal traffic again
```

> Watch the direction of the `sed`: `s/^alert/drop/` blocks, `s/^drop/alert/` restores.

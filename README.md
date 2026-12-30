# Vulner

Automated network vulnerability and weak-credential scanner built for the Penetration Testing (ZX301) final project at Cyberium Simulator.

## What It Does

- Prompts for a target network range, output directory name (default `vulner`), confirmation, and scan mode (`basic` or `full`).
- Maps live hosts, open ports, and service versions; `full` mode adds NSE vulnerability checks and `searchsploit` exploit lookups.
- Audits weak credentials across login services (SSH, RDP, FTP, Telnet) using a built-in list or custom user/password files.
- Prints a final summary with elapsed runtime, supports searching report logs, and packages results (`logs_*`, `reports_*`, `results.zip`).

## Tools & Stack

- Bash
- Nmap (and NSE scripts)
- searchsploit
- Hydra / Medusa

## Usage

bash
sudo ./pt.sh

Choose an output directory, confirm the target subnet, pick basic or full, and supply credential lists if desired.

Project Report & Scope
Full write-up and sanitized screenshots: Vulner.pdf (script access per repo/course rules).

Intended strictly for authorized lab networks; redact lab credentials and host details before sharing.

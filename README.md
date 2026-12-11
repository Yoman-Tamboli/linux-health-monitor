# Linux Server Health & Security Monitor

A lightweight, automated Bash monitoring tool for Linux servers that tracks system vitals, critical services, and SSH brute-force login attempts—sending real-time alerts to Discord via webhooks.

---

## Features
* **System Vitals Monitoring:** Tracks Disk usage (`df`), RAM utilization (`free`), and 1-minute CPU load average (`uptime`) against configurable thresholds.
* **Service Watchdog:** Uses `pgrep` to verify that critical processes (e.g., `nginx`, `bash`) are actively running.
* **SSH Security Auditing:** Scans `/var/log/auth.log` (with automatic fallback to a mock log for container testing) to detect repeated failed SSH password attempts.
* **Real-Time Discord Alerts:** Dispatches consolidated JSON payloads via `curl` webhooks whenever any threshold is breached.
* **Secret Management:** Keeps webhook credentials out of source control using `.env` and `.gitignore`.
* **Automated Scheduling:** Designed to run persistently in the background via `cron`.

---

## Tech Stack
* **OS / Shell:** Ubuntu Linux, Bash
* **CLI Tools:** `awk`, `grep`, `tr`, `df`, `free`, `uptime`, `pgrep`, `curl`, `cron`
* **Integrations:** Discord Webhooks (REST / JSON)

---

## Quick Start

1. **Clone the repository:**
   ```bash
   git clone https://github.com/Yoman-Tamboli/linux-health-monitor.git
   cd linux-health-monitor
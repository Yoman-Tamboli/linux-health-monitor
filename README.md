# Linux Server Health & Security Monitor

A lightweight, automated Bash monitoring tool for Linux servers that tracks system vitals, critical services, and SSH brute-force login attempts—sending real-time alerts to Discord via webhooks.

---

## Features
- **System Vitals Monitoring:** Tracks Disk usage (`df -hP`), available RAM utilization (`free`), and 1-minute CPU load average (`/proc/loadavg`) against dynamic core-aware thresholds (`nproc`).
- **Service Watchdog:** Uses `pgrep` to verify that critical system daemons (e.g., `sshd`, `cron`) are actively running.
- **SSH Security Auditing:** Scans the latest 200 entries (`tail`) of `/var/log/auth.log` to detect repeated failed SSH login attempts without re-alerting on stale logs, with an opt-in mock log (`USE_SAMPLE_LOG=1`) for testing.
- **Real-Time Discord Alerts:** Dispatches consolidated JSON payloads via `curl -fsS` webhooks with HTTP error checking whenever any threshold is breached.
- **Secret Management:** Keeps webhook credentials out of source control using `.env` and `.gitignore`.
- **Cron-Safe Execution:** Automatically resolves its own directory at runtime so relative paths and `.env` load reliably under `cron`.

---

## Tech Stack
- **OS / Shell:** Ubuntu Linux, Bash
- **CLI Tools:** `awk`, `grep`, `cut`, `tail`, `tr`, `df`, `free`, `nproc`, `pgrep`, `curl`, `cron`
- **Integrations:** Discord Webhooks (REST / JSON)

---

## Quick Start

1. **Clone the repository:**
   ```bash
   git clone [https://github.com/Yoman-Tamboli/linux-health-monitor.git](https://github.com/Yoman-Tamboli/linux-health-monitor.git)
   cd linux-health-monitor
   ```

2. **Configure your Discord webhook:**
   ```bash
   cp .env.example .env
   ```
   Open `.env` and paste your Discord webhook URL into `DISCORD_WEBHOOK_URL`.

3. **Make the script executable and run it:**
   ```bash
   chmod +x monitor.sh
   ./monitor.sh
   ```

4. **Test SSH security alerts with the sample log:**
   ```bash
   USE_SAMPLE_LOG=1 ./monitor.sh
   ```

5. **Schedule with `cron` (optional):**
   Run `crontab -e` and add a schedule (e.g., every 15 minutes):
   ```cron
   */15 * * * * /path/to/linux-health-monitor/monitor.sh >> /path/to/linux-health-monitor/monitor.log 2>&1
   ```
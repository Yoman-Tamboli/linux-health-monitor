#!/bin/bash

# Move to the script's directory so .env and relative paths work under cron
cd "$(dirname "$(readlink -f "$0")")" || exit 1

# Load environment variables (DISCORD_WEBHOOK_URL)
if [ -f ".env" ]; then
    source .env
fi

# Thresholds
DISK_THRESHOLD=80
RAM_THRESHOLD=80
CPU_THRESHOLD=$(nproc)
FAILED_LOGIN_THRESHOLD=3
LOG_LINES=200

# Services to monitor (use "crond" instead of "cron" on RHEL/CentOS)
SERVICES="sshd cron"

# Determine security log path (opt-in sample log via USE_SAMPLE_LOG=1)
if [ -r "/var/log/auth.log" ]; then
    LOG_FILE="/var/log/auth.log"
elif [ "$USE_SAMPLE_LOG" = "1" ]; then
    LOG_FILE="./sample_auth.log"
else
    LOG_FILE=""
fi

HOSTNAME=$(hostname)
TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')
ALERTS=""

echo "===================================="
echo "Linux Health Monitor - $HOSTNAME"
echo "Time: $TIMESTAMP"
echo "===================================="

# 1. System Vitals
DISK_USAGE=$(df -hP / | awk 'NR==2 {print $5}' | tr -d '%')
RAM_USAGE=$(free -m | awk 'NR==2 {printf "%.0f", ($2-$7)/$2 * 100}')
CPU_LOAD=$(cut -d' ' -f1 /proc/loadavg)

echo "Disk Usage : ${DISK_USAGE}% (Limit: ${DISK_THRESHOLD}%)"
echo "RAM Usage  : ${RAM_USAGE}% (Limit: ${RAM_THRESHOLD}%)"
echo "CPU Load   : ${CPU_LOAD} (Limit: ${CPU_THRESHOLD})"
echo "------------------------------------"

if [ "$DISK_USAGE" -gt "$DISK_THRESHOLD" ]; then
    ALERTS="${ALERTS}[WARNING] High Disk Usage: ${DISK_USAGE}% (Limit: ${DISK_THRESHOLD}%)\n"
fi

if [ "$RAM_USAGE" -gt "$RAM_THRESHOLD" ]; then
    ALERTS="${ALERTS}[WARNING] High RAM Usage: ${RAM_USAGE}% (Limit: ${RAM_THRESHOLD}%)\n"
fi

if awk "BEGIN {exit !($CPU_LOAD > $CPU_THRESHOLD)}"; then
    ALERTS="${ALERTS}[WARNING] High CPU Load: ${CPU_LOAD} (Limit: ${CPU_THRESHOLD})\n"
fi

# 2. Service Watchdog
for service in $SERVICES; do
    if pgrep -x "$service" > /dev/null; then
        echo "[OK]   $service is running"
    else
        echo "[DOWN] $service is NOT running!"
        ALERTS="${ALERTS}[WARNING] Service DOWN: $service\n"
    fi
done
echo "------------------------------------"

# 3. SSH Security Audit (recent entries only)
if [ -n "$LOG_FILE" ] && [ -r "$LOG_FILE" ]; then
    FAILED_LOGINS=$(tail -n "$LOG_LINES" "$LOG_FILE" | grep -c "Failed password")
    FAILED_LOGINS=${FAILED_LOGINS:-0}

    echo "Security Log  : $LOG_FILE"
    echo "Failed Logins : $FAILED_LOGINS (Limit: $FAILED_LOGIN_THRESHOLD)"

    if [ "$FAILED_LOGINS" -gt "$FAILED_LOGIN_THRESHOLD" ]; then
        ALERTS="${ALERTS}[SECURITY] $FAILED_LOGINS failed SSH login attempts detected!\n"
    fi
else
    echo "Security Log  : Not readable (set USE_SAMPLE_LOG=1 to test with sample_auth.log)"
fi
echo "------------------------------------"

# 4. Dispatch Consolidated Alert to Discord
if [ -n "$ALERTS" ]; then
    echo "ALERTS TRIGGERED:"
    echo -e "$ALERTS"

    if [ -z "$DISCORD_WEBHOOK_URL" ]; then
        echo "Discord alert SKIPPED (DISCORD_WEBHOOK_URL not set in .env)"
        exit 1
    fi

    PAYLOAD="{\"content\": \"**Server Alert: ${HOSTNAME}** (${TIMESTAMP})\\n\`\`\`\\n${ALERTS}\`\`\`\"}"

    if curl -fsS -H "Content-Type: application/json" -X POST -d "$PAYLOAD" "$DISCORD_WEBHOOK_URL" > /dev/null; then
        echo "Discord alert sent!"
    else
        echo "Discord alert FAILED (check your webhook URL)"
    fi
else
    echo "All systems healthy. No alerts triggered."
fi
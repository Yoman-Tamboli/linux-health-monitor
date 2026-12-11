#!/bin/bash

# Load secret webhook URL from .env if the file exists
if [ -f ".env" ]; then
    source .env
fi

# --- Warning Limits (Thresholds) ---
DISK_THRESHOLD=80
RAM_THRESHOLD=80
CPU_THRESHOLD=2.0
FAILED_LOGIN_THRESHOLD=3

# Services to monitor (space-separated list)
SERVICES="bash nginx"

# Security log path (uses real Ubuntu log if present, otherwise our test log)
if [ -f "/var/log/auth.log" ]; then
    LOG_FILE="/var/log/auth.log"
else
    LOG_FILE="./sample_auth.log"
fi

ALERTS=""

# --- 1. Disk Check ---
DISK_USAGE=$(df -h / | awk 'NR==2 {print $5}' | tr -d '%')

# --- 2. RAM Check ---
RAM_USAGE=$(free -m | awk 'NR==2 {printf "%.0f", $3/$2 * 100}')

# --- 3. CPU Load Check (1-minute average) ---
CPU_LOAD=$(uptime | awk -F'load average:' '{print $2}' | awk -F',' '{print $1}' | tr -d ' ')
IS_CPU_HIGH=$(awk -v load="$CPU_LOAD" -v thresh="$CPU_THRESHOLD" 'BEGIN {print (load > thresh) ? 1 : 0}')

# --- Print System Vitals ---
echo "=============================="
echo "   SERVER HEALTH REPORT"
echo "=============================="
echo "Disk Usage : ${DISK_USAGE}% (Limit: ${DISK_THRESHOLD}%)"
echo "RAM Usage  : ${RAM_USAGE}% (Limit: ${RAM_THRESHOLD}%)"
echo "CPU Load   : ${CPU_LOAD} (Limit: ${CPU_THRESHOLD})"
echo "------------------------------"

if [ "$DISK_USAGE" -gt "$DISK_THRESHOLD" ]; then
    ALERTS+="[WARNING] High Disk Usage: ${DISK_USAGE}%\n"
fi

if [ "$RAM_USAGE" -gt "$RAM_THRESHOLD" ]; then
    ALERTS+="[WARNING] High RAM Usage: ${RAM_USAGE}%\n"
fi

if [ "$IS_CPU_HIGH" -eq 1 ]; then
    ALERTS+="[WARNING] High CPU Load: ${CPU_LOAD}\n"
fi

# --- 4. Critical Services Check ---
echo "Service Status:"
for SERVICE in $SERVICES; do
    if pgrep -x "$SERVICE" > /dev/null; then
        echo "  [OK]   $SERVICE is running"
    else
        echo "  [DOWN] $SERVICE is NOT running!"
        ALERTS+="[WARNING] Service DOWN: ${SERVICE}\n"
    fi
done
echo "------------------------------"

# --- 5. Security Check (Failed SSH Logins) ---
if [ -f "$LOG_FILE" ]; then
    FAILED_LOGINS=$(grep -c "Failed password" "$LOG_FILE")
    echo "Security Log   : $LOG_FILE"
    echo "Failed Logins  : $FAILED_LOGINS (Limit: ${FAILED_LOGIN_THRESHOLD})"
    
    if [ "$FAILED_LOGINS" -gt "$FAILED_LOGIN_THRESHOLD" ]; then
        ALERTS+="[SECURITY] ${FAILED_LOGINS} failed SSH login attempts detected!\n"
    fi
else
    echo "Security Log   : Not found (skipping check)"
fi
echo "------------------------------"

# --- Final Alert Summary & Discord Notification ---
if [ -n "$ALERTS" ]; then
    echo "ALERTS TRIGGERED:"
    echo -e "$ALERTS"

    if [ -n "$DISCORD_WEBHOOK_URL" ]; then
        HOSTNAME=$(hostname)
        PAYLOAD="{\"content\": \"**Server Health Alert (${HOSTNAME})**\n${ALERTS}\"}"
        
        curl -s -H "Content-Type: application/json" -X POST -d "$PAYLOAD" "$DISCORD_WEBHOOK_URL"
        echo "Discord alert sent!"
    else
        echo "Note: DISCORD_WEBHOOK_URL not set. Skipping Discord notification."
    fi
else
    echo "ALL SYSTEMS HEALTHY. No alerts triggered."
fi
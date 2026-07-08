#!/bin/sh
set -e

# Set timezone if TZ environment variable is provided
if [ -n "${TZ}" ]; then
    echo "Setting timezone to: ${TZ}"
    if [ -f "/usr/share/zoneinfo/${TZ}" ]; then
        ln -sf "/usr/share/zoneinfo/${TZ}" /etc/localtime
        echo "${TZ}" > /etc/timezone
        echo "Timezone set successfully"
    else
        echo "Warning: Timezone ${TZ} not found, using container default"
    fi
fi

echo "[$(date)] Starting cron service..."
echo "[$(date)] Current timezone: $(cat /etc/timezone 2>/dev/null || echo 'UTC (default)')"

# Create log file if it doesn't exist
touch /app/cron.log

# Add cron jobs to root's crontab
(crontab -l 2>/dev/null || true; echo "# Autobook - Runs every Monday at 00:01") | crontab -
(crontab -l; echo "1 0 * * 1 cd /app && ./condeco-cli-linux-x64 --autobook >> /app/cron.log 2>&1") | crontab -

echo "[$(date)] Cron jobs configured:"
echo "  - Autobook: Mondays at 00:01"

if [ "${ENABLE_CHECKIN:-false}" = "true" ]; then
    (crontab -l; echo "# Check-in - Runs every weekday (Mon-Fri) at 07:00") | crontab -
    (crontab -l; echo "0 7 * * 1-5 cd /app && ./condeco-cli-linux-x64 --checkin >> /app/cron.log 2>&1") | crontab -
    echo "  - Check-in: Mon-Fri at 07:00 (enabled)"
else
    echo "  - Check-in: Disabled (set ENABLE_CHECKIN=true to enable)"
fi

# Display the crontab for verification
echo "[$(date)] Current crontab:"
crontab -l

# Trap SIGTERM and SIGINT for graceful shutdown
trap 'echo "[$(date)] Received shutdown signal, stopping cron..."; kill -TERM $CRON_PID 2>/dev/null; exit 0' TERM INT

echo "[$(date)] Starting cron in foreground..."
cron -f &
CRON_PID=$!

echo "[$(date)] Cron started with PID: $CRON_PID"
tail -f /app/cron.log &

# Wait for cron process (keeps container alive)
wait $CRON_PID

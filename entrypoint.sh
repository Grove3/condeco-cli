#!/bin/sh
set -e

# ---------------------------------------------------------------------------
# Schedule is controlled entirely from the environment (compose.yml), e.g.:
#   ENABLE_AUTOBOOK  (default true)   AUTOBOOK_CRON (default "1 0 * * 1")
#   ENABLE_CHECKIN   (default false)  CHECKIN_CRON  (default "0 7 * * 1-5")
#   AUTOBOOK_ARGS    (default "--autobook --wait-for-rollover 30")
#   CHECKIN_ARGS     (default "--checkin")
# CRON values are standard 5-field expressions, interpreted in $TZ.
# ---------------------------------------------------------------------------

EXE="/app/condeco-cli-linux-x64"
LOG="/app/cron.log"

ENABLE_AUTOBOOK="${ENABLE_AUTOBOOK:-true}"
AUTOBOOK_CRON="${AUTOBOOK_CRON:-1 0 * * 1}"
AUTOBOOK_ARGS="${AUTOBOOK_ARGS:---autobook --wait-for-rollover 30}"

ENABLE_CHECKIN="${ENABLE_CHECKIN:-false}"
CHECKIN_CRON="${CHECKIN_CRON:-0 7 * * 1-5}"
CHECKIN_ARGS="${CHECKIN_ARGS:---checkin}"

# Set timezone if TZ is provided, so both cron and the app use local time.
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

echo "[$(date)] Current timezone: $(cat /etc/timezone 2>/dev/null || echo 'UTC (default)')"

touch "$LOG"

# Build a fresh crontab from the environment. Export TZ into it so the jobs
# (and the app they launch) resolve local time the same way.
CRON_FILE="$(mktemp)"
[ -n "${TZ}" ] && echo "TZ=${TZ}" >> "$CRON_FILE"

echo "[$(date)] Scheduling:"

if [ "${ENABLE_AUTOBOOK}" = "true" ]; then
    echo "# condeco-cli autobook" >> "$CRON_FILE"
    echo "${AUTOBOOK_CRON} cd /app && ${EXE} ${AUTOBOOK_ARGS} >> ${LOG} 2>&1" >> "$CRON_FILE"
    echo "  - Autobook: '${AUTOBOOK_CRON}'  (${AUTOBOOK_ARGS})"
else
    echo "  - Autobook: disabled (set ENABLE_AUTOBOOK=true)"
fi

if [ "${ENABLE_CHECKIN}" = "true" ]; then
    echo "# condeco-cli checkin" >> "$CRON_FILE"
    echo "${CHECKIN_CRON} cd /app && ${EXE} ${CHECKIN_ARGS} >> ${LOG} 2>&1" >> "$CRON_FILE"
    echo "  - Check-in: '${CHECKIN_CRON}'  (${CHECKIN_ARGS})"
else
    echo "  - Check-in: disabled (set ENABLE_CHECKIN=true)"
fi

crontab "$CRON_FILE"
rm -f "$CRON_FILE"

echo "[$(date)] Installed crontab:"
crontab -l

# Graceful shutdown: stop cron on SIGTERM/SIGINT.
trap 'echo "[$(date)] Shutting down cron..."; kill -TERM "$CRON_PID" 2>/dev/null; exit 0' TERM INT

echo "[$(date)] Starting cron in foreground..."
cron -f &
CRON_PID=$!

tail -f "$LOG" &

# Keep the container alive on cron.
wait "$CRON_PID"

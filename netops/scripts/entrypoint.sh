#!/bin/bash
# No "set -e": a failed report is logged and monitoring carries on.

log() { echo "[netops01] $(date '+%H:%M:%S') $*"; }

INTERVAL="${MONITOR_INTERVAL:-60}"
STARTUP_WAIT="${STARTUP_WAIT:-45}"

log "Network Operations Manager starting..."

# Send traffic for the lab zones through fw01 instead of the Docker gateway
# (.254), so mgmt -> LAN/DMZ works and replies to LAN/DMZ go back through
# the firewall. "replace" keeps this idempotent across restarts.
FW_MGMT_IP="${FW_MGMT_IP:-172.20.0.2}"
for net in 10.10.0.0/16 192.168.1.112/28; do
    if ip route replace "$net" via "$FW_MGMT_IP" 2>/dev/null; then
        log "Route $net via fw01 ($FW_MGMT_IP)"
    else
        log "WARNING: could not add route $net via $FW_MGMT_IP"
    fi
done
log "Waiting ${STARTUP_WAIT} s for fw01 and rt01 to initialise..."
sleep "$STARTUP_WAIT"

log "Entering continuous monitoring loop (every ${INTERVAL} s)..."
# monitor.py runs its own loop and survives per-section errors.
# exec makes it PID 1 so "docker stop" shuts it down cleanly.
exec python3 /monitor.py --interval "$INTERVAL"

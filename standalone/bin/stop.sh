#!/usr/bin/env bash
#
# Stops a Tridion Content Delivery service.
# Example
#   stop.sh
#

BASEDIR=$(dirname "$0")
cd "$BASEDIR/.." || exit

PID_FILE="tridion-service-container.pid"
if [ -f $PID_FILE ]; then
    if ps -p "$(cat $PID_FILE)" >/dev/null; then
        echo "Stopping the service using PID file with process id."
        kill -TERM "$(cat $PID_FILE)"
        echo "Service stopped."
    else
        echo "The service is not started or failed to start last time."
    fi
    rm $PID_FILE &>/dev/null
elif pgrep -f "ServiceContainer" >/dev/null; then
    if [ "$(pgrep -f "ServiceContainer" | wc -l)" -gt 1 ]; then
        echo "More than one ServiceContainer is running. Unable to identify which to stop."
    else
        echo "Stopping the service using command line match by main class."
        pkill -f "ServiceContainer"
        echo "Service stopped."
    fi
else
    echo "The service is not started."
fi

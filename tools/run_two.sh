#!/usr/bin/env bash
# Launch a host and a client side by side on this machine.
# Any extra arguments go to both instances, e.g.  tools/run_two.sh --latency=120
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"

"$GODOT" --path . --position 40,80 --resolution 960x540 -- --host "$@" &
HOST_PID=$!
sleep 1
"$GODOT" --path . --position 1020,80 --resolution 960x540 -- --join=127.0.0.1 "$@" &
CLIENT_PID=$!

trap 'kill "$HOST_PID" "$CLIENT_PID" 2>/dev/null || true' EXIT INT TERM
wait

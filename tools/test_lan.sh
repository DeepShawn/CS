#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
host_log="$(mktemp)"
godot --headless -s tests/lan.gd -- host >"$host_log" 2>&1 &
host=$!
trap 'kill "$host" 2>/dev/null || true ; cat "$host_log" ; rm -f "$host_log"' EXIT
for poll in $(seq 1 150)
do
    grep -q 'HOST READY' "$host_log" && break
    sleep .1
done
godot --headless -s tests/lan.gd -- client
wait "$host"

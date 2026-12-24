#!/bin/sh
# Runs every test and fails on script errors too, since the runner alone cannot see them.
# Usage: tests/run.sh [log file]
root=$(cd "$(dirname "$0")/.." && pwd)
log=${1:-"$root/captures/tests.log"}
mkdir -p "$(dirname "$log")"
godot --headless --path "$root" res://tests/runner.tscn > "$log" 2>&1
status=$?
grep -E "^FAIL|tests run" "$log"
if grep -q "SCRIPT ERROR" "$log"; then
	echo "Script errors:"
	grep -A4 "SCRIPT ERROR" "$log" | head -40
	status=1
fi
exit $status

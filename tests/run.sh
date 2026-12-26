#!/bin/sh
# Runs every test and fails on script errors too, since the runner alone cannot see them.
# Usage: tests/run.sh [log file] [test_hud,test_menu to run only those files]
# GODOT names another program than `godot`, as Windows needs.
root=$(cd "$(dirname "$0")/.." && pwd)
log=${1:-"$root/captures/tests.log"}
mkdir -p "$(dirname "$log")"
"${GODOT:-godot}" --headless --fixed-fps 60 --path "$root" res://tests/runner.tscn -- ${2:+"--only=$2"} > "$log" 2>&1
status=$?
grep -E "^FAIL|tests run" "$log"
if grep -q "SCRIPT ERROR" "$log"; then
	echo "Script errors:"
	grep -A4 "SCRIPT ERROR" "$log" | head -40
	status=1
fi
# Leaks reported while quitting are a separate matter; anything else the engine complains about is a fault.
if grep -E "^ERROR" "$log" | grep -qvE "at exit|Expected test error"; then
	echo "Engine errors:"
	grep -E "^ERROR" "$log" | grep -vE "at exit" | sort | uniq -c | sort -rn | head -10
	status=1
fi
exit $status

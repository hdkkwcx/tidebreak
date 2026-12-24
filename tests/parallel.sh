#!/bin/sh
# Runs every test like run.sh, but each file in its own process, several at a time.
# Usage: tests/parallel.sh [how many at once, 8 unless given] [test_hud,test_menu to run only those files]
root=$(cd "$(dirname "$0")/.." && pwd)
logs="$root/captures/parts"
mkdir -p "$logs"
rm -f "$logs"/test_*.log "$logs"/test_*.out
if [ -n "$2" ]; then
	names=$(echo "$2" | tr ',' '\n')
else
	# The slowest first, so that none of them is left to run alone at the end.
	slow="test_delivery_in_streets test_delivery_in_streets_2 test_delivery_to_places test_delivery_to_places_2 test_delivery_to_places_3 test_missions_in_city test_side_jobs test_races test_boats"
	rest=$(cd "$root/tests" && ls test_*.gd | sed 's/\.gd$//' | grep -vx test_case)
	names=$( (echo "$slow" | tr ' ' '\n'; echo "$rest") | awk '!seen[$0]++')
fi
echo "$names" | xargs -P "${1:-8}" -n 1 sh -c '
	start=$(date +%s)
	"$0/tests/run.sh" "$0/captures/parts/$1.log" "$1" > "$0/captures/parts/$1.out" 2>&1
	status=$?
	echo "$(($(date +%s) - start)) s  $1  $(grep "tests run" "$0/captures/parts/$1.out" || echo "no result")"
	[ $status -eq 0 ] || { cat "$0/captures/parts/$1.out"; exit 1; }
' "$root"
status=$?
awk '/tests run/ {n += $1; f += $4} END {print n " tests run, " f " failed in all"}' "$logs"/*.out
[ $status -eq 0 ] || echo "FAILED"
exit $status

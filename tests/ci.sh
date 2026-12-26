#!/bin/sh
# One part of the tests on GitHub's machines. A file that fails runs once more by itself, because a few depend on how busy
# the machine is; the report names it even when it passes then.
# Usage: PART=1/6 tests/ci.sh
root=$(cd "$(dirname "$0")/.." && pwd)
parts="$root/captures/parts"
report=${GITHUB_STEP_SUMMARY:-/dev/stdout}
"$root/tests/parallel.sh" 3 && exit 0
if [ ! -s "$parts/failed.txt" ]; then
	echo "The tests of part $PART did not run properly." >> "$report"
	exit 1
fi
rm -rf "$root/captures/first_try"
cp -R "$parts" "$root/captures/first_try"
again=$(paste -sd, "$parts/failed.txt")
echo "Once more: $again"
PART= "$root/tests/parallel.sh" 1 "$again"
status=$?
if [ $status -eq 0 ]; then
	echo "- Failed first, passed on the second try: $again" >> "$report"
	echo "::warning::Failed first, passed on the second try: $again"
else
	echo "- **Failed twice:** $(paste -sd, "$parts/failed.txt") (first try: $again)" >> "$report"
fi
exit $status

#!/bin/sh
# Exports the game for Windows and packs it for friends: build/Tidebreak-Windows.zip
# Needs windows_release_x86_64.exe from the official export templates of this Godot version.
set -e
root=$(cd "$(dirname "$0")/../.." && pwd)
here="$root/tools/windows"
out="$root/build/windows/Tidebreak"
zip="$root/build/Tidebreak-Windows.zip"
log="$root/captures/export_windows.log"
rm -rf "$out" "$zip"
mkdir -p "$out/licences" "$root/captures"
godot --headless --path "$root" --export-release "Windows Desktop" "$out/Tidebreak.exe" > "$log" 2>&1
if grep -E "^(ERROR|SCRIPT ERROR)" "$log" || [ ! -s "$out/Tidebreak.exe" ] || [ ! -s "$out/Tidebreak.pck" ]; then
	echo "The export failed, see $log"
	exit 1
fi
# Notepad and cmd want Windows line endings.
for name in "READ ME.txt" "Start with Vulkan.bat"; do
	sed 's/$/\r/' "$here/$name" > "$out/$name"
done
cp "$here/licences/"*.txt "$out/licences/"
cp "$root/assets/fonts/archivo/OFL.txt" "$out/licences/Archivo.txt"
cp "$root/assets/fonts/libre_caslon/OFL.txt" "$out/licences/Libre Caslon Text.txt"
cp "$root/docs/CREDITS.md" "$out/licences/Credits.txt"
cd "$root/build/windows"
zip -q -r -X -1 "$zip" Tidebreak -x "*.DS_Store"
unzip -tq "$zip"
ls -lh "$zip"

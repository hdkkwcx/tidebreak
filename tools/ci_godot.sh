#!/bin/sh
# Puts the Godot named by GODOT_URL on the path of a GitHub machine, if its checksum is right.
set -e
place="$HOME/godot"
mkdir -p "$place"
curl -sSfL --retry 3 -o "$place/godot.zip" "$GODOT_URL"
echo "$GODOT_SHA256  $place/godot.zip" | sha256sum -c -
unzip -qo "$place/godot.zip" -d "$place"
sudo ln -sf "$place"/Godot_*_linux.x86_64 /usr/local/bin/godot
godot --version

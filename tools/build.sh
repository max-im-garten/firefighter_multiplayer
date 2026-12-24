#!/bin/sh
# Makes the Linux build: dist/hold-the-hose-linux.tar.gz. Needs Godot 4.8 with its export templates.
cd "$(dirname "$0")/.." || exit 1
rm -rf dist/hold-the-hose dist/hold-the-hose-linux.tar.gz; mkdir -p dist/hold-the-hose
godot --headless --path . --import >/dev/null 2>&1
godot --headless --path . --export-release Linux 2>&1 | grep -E "ERROR|WARNING"
[ -x dist/hold-the-hose/hold-the-hose.x86_64 ] || { echo "Build failed"; exit 1; }
cat > dist/hold-the-hose/README.txt <<'T'
Hold the Hose!

Start: double-click hold-the-hose.x86_64, or in a terminal: ./hold-the-hose.x86_64
(If nothing happens: allow it to run with  chmod +x hold-the-hose.x86_64 )

Playing together: one player chooses "Host a game". In the same network the game shows up in everybody's list.
Over the internet the host has to forward port 24680 (UDP) in the router, and the friends type the address.
T
cp -r assets/fonts/*LICENSE* assets/fonts/*OFL* dist/hold-the-hose/ 
tar -C dist -czf dist/hold-the-hose-linux.tar.gz hold-the-hose && ls -la dist dist/hold-the-hose

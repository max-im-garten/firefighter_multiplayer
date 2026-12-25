#!/bin/sh
# Pictures of the game in shots/. Usage: tools/shots.sh [views]   for example: tools/shots.sh shed,team
cd "$(dirname "$0")/.." || exit 1
godot --headless --path . --import >/dev/null 2>&1
xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 20 -- --script=shots --level=${LEVEL:-hose} --out=shots --views="${1:-title,start,tuning,shed,team,towers,fire,jet,puddle}" 2>&1 | grep -E "SCRIPT|SHADER|rror:|res://"

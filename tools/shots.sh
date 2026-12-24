#!/bin/sh
# Pictures of all art styles in shots/. Usage: tools/shots.sh [views] [styles] [real]   for example: tools/shots.sh shed,team 0,2
cd "$(dirname "$0")/.." || exit 1
godot --headless --path . --import >/dev/null 2>&1
xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 20 -- --script=shots --out=shots --views="${1:-title,shed,team,towers}" --looks="${2:-0,1,2,3,4}" ${3:+--real} 2>&1 | grep -E "ERROR|error|at:|res://"

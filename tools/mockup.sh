#!/bin/sh
# Pictures of one style mockup in shots/mockups/. Usage: tools/mockup.sh clay [views] [WxH] [more]
#   tools/mockup.sh clay crew 960x540
#   tools/mockup.sh clay free 960x540 "--from=2,1.5,0 --to=0,1,-3 --fov=30"      (a camera of your own)
cd "$(dirname "$0")/.." || exit 1
size=${3:-960x540}
lock=/tmp/mockup.$(( $$ % 3 )).lock # at most three at the same time
flock $lock xvfb-run -a -s "-screen 0 ${size}x24" timeout 100 godot --path . --resolution "$size" --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 20 -- --script=mockup --name="$1" --views="${2:-play,crew,yard}" $4 2>&1 | grep -E "SCRIPT|SHADER|rror|missing|res://|print:"

#!/bin/sh
# Runs a test that takes pictures. Usage: tools/pic.sh <test> <WxH> [arguments of the test]   for example: tools/pic.sh shots 1280x720 --views=shed --level=hose
cd "$(dirname "$0")/.." || exit 1
name=$1; size=$2; shift 2
exec flock "/tmp/pic.$(( $$ % 3 )).lock" xvfb-run -a -s "-screen 0 ${size}x24" timeout 110 godot --path . --resolution "$size" --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 20 -- --script="$name" "$@" 2>&1 | grep -vE "^Godot|^OpenGL|^$|^WARNING: Blend|leaked" | awk "!seen[\$0]++" | head -40

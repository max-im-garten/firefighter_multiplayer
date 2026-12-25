#!/bin/sh
# Films parts of the clay stage. Usage: tools/film.sh <folder> <part> [part ...]   parts: moves walk hose fire shed water snake. Makes <folder>/<part>.mp4
cd "$(dirname "$0")/.." || exit 1
out=$1; shift
for p in "$@"; do
	timeout 280 xvfb-run -a -s "-screen 0 ${SIZE:-960x540}x24" godot --path . --resolution "${SIZE:-960x540}" --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 24 -- --script=film --level=stage --out="$out" --part="$p" 2>&1 | grep -E "SCRIPT|rror:" -A1 | head -8
	ffmpeg -loglevel error -y -framerate 24 -i "$out/${p}_%04d.jpg" -pix_fmt yuv420p -crf 20 "$out/$p.mp4"
done

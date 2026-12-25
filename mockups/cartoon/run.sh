#!/bin/sh
# builds parts, two at a time, and prints only the results
cd "$(dirname "$0")"; echo "$@" | tr ' ' '\n' | xargs -P2 -I{} sh -c '/home/user/tools/py/bin/python make.py {} 2>&1 | grep -E "^saved|Error|line " | sed "s#/home/user/firefighter_multiplayer/mockups/cartoon/##"'

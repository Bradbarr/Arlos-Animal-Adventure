#!/bin/sh
# Plays the game by itself under a virtual screen. Screenshots go to /tmp/gshots.
G=${GODOT:-/home/claude/godot-bin/Godot_v4.7.1-stable_linux.x86_64}
cd "$(dirname "$0")"
timeout 180 xvfb-run -a -s "-screen 0 1280x720x24" "$G" --path . --rendering-driver opengl3 --resolution ${RES:-960x540} -- --bot=${1:-bot} 2>&1 | grep -v "ALSA\|audio\|dummy\|^$\|initialize\|V-Sync\|set_use_vsync\|status < 0\|Mesa\|Godot Engine"

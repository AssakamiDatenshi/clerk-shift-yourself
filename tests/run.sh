#!/bin/sh
# usage: sh tests/run.sh  (Git Bash)
G="${GODOT:-/c/Users/artur/Desktop/Pixel CLAY/godot/Godot_v4.7.2-stable_win64_console.exe}"
"$G" --headless --path . --import >/dev/null 2>&1
timeout 150 "$G" --headless --path . res://tests/test_runner.tscn 2>&1 | grep -v "^$" | tail -40

#!/bin/sh
# Assembles the frames written by capture_screenshots_test.dart into ../doc/screenshots/demo.gif.
# Usage: tool/make_gif.sh [frames_dir]   (default: build/capture_frames)
set -e
frames="${1:-build/capture_frames}"
out="../doc/screenshots/demo.gif"
filters="fps=15,scale=360:-1:flags=lanczos"
ffmpeg -y -loglevel error -framerate 15 -i "$frames/f%04d.png" -vf "$filters,palettegen=max_colors=96" "$frames/palette.png"
ffmpeg -y -loglevel error -framerate 15 -i "$frames/f%04d.png" -i "$frames/palette.png" \
  -lavfi "$filters [x]; [x][1:v] paletteuse=dither=bayer:bayer_scale=5" -loop 0 "$out"
ls -l "$out"

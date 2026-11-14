#!/usr/bin/env bash
# Colle clip1.mp4 ... clip4.mp4 en une seule video de 20 s.
set -euo pipefail
cd "$(dirname "$0")"
ffmpeg -y -i clip1.mp4 -i clip2.mp4 -i clip3.mp4 -i clip4.mp4 \
  -filter_complex "[0:v]scale=480:832,setsar=1,fps=16[a];[1:v]scale=480:832,setsar=1,fps=16[b];[2:v]scale=480:832,setsar=1,fps=16[c];[3:v]scale=480:832,setsar=1,fps=16[d];[a][b][c][d]concat=n=4:v=1:a=0[v]" \
  -map "[v]" -c:v libx264 -pix_fmt yuv420p -crf 18 anime_foot_20s.mp4
echo "OK : anime_foot_20s.mp4"

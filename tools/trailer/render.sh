#!/usr/bin/env bash
# Renders the vertical promo trailer: plays tools/trailer/trailer.tscn with the real game,
# saves every frame, then joins them with the game's own music and sound effects into an MP4
# for TikTok. trailer.gd writes cues.txt ("sound seconds") so the sounds land on their moments.
#   tools/trailer/render.sh [output.mp4]
set -euo pipefail
cd "$(dirname "$0")/../.."
OUT="${1:-export/khmer-wildlands-trailer.mp4}"
FRAMES="$(mktemp -d)"
MUSIC="audio/music/festival_boats_on_the_river.wav"
mkdir -p "$(dirname "$OUT")"

godot --path . --fixed-fps 30 --audio-driver Dummy res://tools/trailer/trailer.tscn -- "$FRAMES"
N=$(ls "$FRAMES"/frame_*.png | wc -l)
DUR=$(awk "BEGIN { printf \"%.2f\", $N / 30 }")
echo "frames: $N  (${DUR}s)"

# music fades in and out; each cue adds its sound effect at its time
INPUTS=(-i "$MUSIC")
FILTER="[1:a]atrim=0:$DUR,afade=t=in:d=0.8,afade=t=out:st=$(awk "BEGIN{print $DUR-1.8}"):d=1.8,volume=0.85[m];"
MIX="[m]"
K=2
while read -r SOUND AT; do
  [ -z "$SOUND" ] && continue
  INPUTS+=(-i "audio/sfx/$SOUND.wav")
  MS=$(awk "BEGIN { printf \"%d\", $AT * 1000 }")
  FILTER+="[$K:a]adelay=$MS|$MS,volume=0.5[s$K];"
  MIX+="[s$K]"
  K=$((K + 1))
done < "$FRAMES/cues.txt"
FILTER+="${MIX}amix=inputs=$((K - 1)):duration=first:normalize=0[a]"

ffmpeg -y -loglevel error -framerate 30 -i "$FRAMES/frame_%05d.png" "${INPUTS[@]}" \
  -filter_complex "$FILTER" \
  -map 0:v -map "[a]" -c:v libx264 -preset slow -crf 18 -pix_fmt yuv420p -r 30 \
  -c:a aac -b:a 192k -movflags +faststart -shortest "$OUT"
rm -rf "$FRAMES"
echo "trailer: $OUT"

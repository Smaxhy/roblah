#!/bin/bash
# One scene of the game, played offline and filmed: tools/ingame/video.sh SCENE OUT.mp4 [seconds]
# (README.md beside this says what it needs and how a scene is written)
#   SKIP=play  the scene isn't played again: what is in the work folder is drawn as it is
#   KEEP=1     (with it) pictures already drawn are kept: only what is missing is drawn
#   PARTS=2    the screen first, then two browsers for the place (else one of each)
#   SIZE=640x360  smaller and three times as fast: for a first look (else 1280x720)
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"; ROOT="$HERE/../.."
SCENE="$1"; OUT="$2"; LONG="$3"
[ -n "$SCENE" ] && [ -n "$OUT" ] || { echo "tools/ingame/video.sh SCENE OUT.mp4 [seconds]"; exit 2; }
WORK="${WORK:-$(dirname "$OUT")/work_$SCENE}"; PY="${PYTHON:-python3}"; PARTS="${PARTS:-1}"
SIZE="${SIZE:-1280x720}"; W="${SIZE%x*}"; H="${SIZE#*x}"
export NODE_PATH="${NODE_PATH:-$(npm root -g)}"
[ -d "$THREE_DIR" ] || { echo "THREE_DIR has to be three's own folder (node_modules/three)"; exit 2; }
mkdir -p "$WORK/pic" "$WORK/hud"; OUT="$(realpath -m "$OUT")"; WORK="$(realpath "$WORK")"
T0=$SECONDS
if [ "$SKIP" != play ]; then
  (cd "$ROOT" && RIG_REAL=1 lune run tools/ingame/play "$SCENE" "$WORK" $LONG)
  KEEP= # (pictures of an older take are written over)
  echo "played: $((SECONDS - T0)) s"
fi
"$PY" -I "$HERE/synth.py" "$WORK" "$WORK/sound.wav"
N=$(node -e 'const h=JSON.parse(require("fs").readFileSync(process.argv[1]+"/head.json"));console.log(h.frames.length)' "$WORK")
# (the screen beside the place: two programs at most)
node "$HERE/hud.js" "$WORK" ${KEEP:+--keep 1} & PIDS=($!)
[ "$PARTS" -gt 1 ] && { wait "${PIDS[0]}"; PIDS=(); }
for ((K = 0; K < PARTS; K++)); do
  node "$HERE/draw.js" "$WORK" --w "$W" --h "$H" --from $((N * K / PARTS)) --to $((N * (K + 1) / PARTS)) ${KEEP:+--keep 1} & PIDS+=($!)
done
for P in "${PIDS[@]}"; do wait "$P"; done
echo "drawn: $((SECONDS - T0)) s"
# a screen that didn't change was drawn once: each picture's own is named in a list
node -e 'const fs=require("fs"),d=process.argv[1],h=JSON.parse(fs.readFileSync(d+"/head.json"));fs.writeFileSync(d+"/hud.txt",h.hud.map(n=>`file ${d}/hud/${String(n).padStart(4,"0")}.png\nduration ${1/h.fps}`).join("\n")+`\nfile ${d}/hud/${String(h.hud[h.hud.length-1]).padStart(4,"0")}.png\n`)' "$WORK"
ffmpeg -v error -y -framerate 24 -i "$WORK/pic/%04d.jpg" -f concat -safe 0 -i "$WORK/hud.txt" -i "$WORK/sound.wav" \
  -filter_complex "[1:v]fps=24,scale=$W:$H:flags=lanczos[h];[0:v]scale=$W:$H:flags=lanczos[p];[p][h]overlay=format=auto:shortest=1,format=yuv420p[v]" -map "[v]" -map 2:a \
  -frames:v "$N" -c:v libx264 -preset medium -crf 18 -r 24 -c:a aac -b:a 192k -movflags +faststart -shortest "$OUT"
echo "$OUT: $((SECONDS - T0)) s in all"
ffprobe -v error -show_entries stream=codec_name,width,height,r_frame_rate,pix_fmt,duration -of compact "$OUT"

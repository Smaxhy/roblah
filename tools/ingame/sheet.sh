#!/bin/bash
# A look at some moments of a scene already played: tools/ingame/sheet.sh WORKDIR 12,60,96 OUT.jpg [columns] [width]
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"; W="$1"; LIST="$2"; OUT="$3"; C="${4:-3}"; WIDE="${5:-640}"
export NODE_PATH="${NODE_PATH:-$(npm root -g)}"
node "$HERE/draw.js" "$W" --only "$LIST" >&2; node "$HERE/hud.js" "$W" --only "$LIST" --core "${CORE:-1}" >&2
IN=(); F=""; I=0
for N in ${LIST//,/ }; do
  H=$(node -e 'const h=JSON.parse(require("fs").readFileSync(process.argv[1]+"/head.json"));console.log(String(h.hud[+process.argv[2]]).padStart(4,"0"))' "$W" "$N")
  IN+=(-i "$W/pic/$(printf %04d "$N").jpg" -i "$W/hud/$H.png"); F+="[$((I * 2)):v][$((I * 2 + 1)):v]overlay,scale=$WIDE:-2[p$I];"; I=$((I + 1))
done
P=""; for ((K = 0; K < I; K++)); do P+="[p$K]"; done
ffmpeg -v error -y "${IN[@]}" -filter_complex "$F${P}concat=n=$I:v=1,tile=${C}x$(((I + C - 1) / C))[v]" -map "[v]" -frames:v 1 -q:v 3 "$OUT"

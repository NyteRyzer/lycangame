#!/bin/bash
# on_a_mac.sh <godot> <folder with BLOODMOON.app> : opens and plays the game several ways and
# sums up which of them crashed. Used by .github/workflows/bloodmoon-mac.yml.
G=$1; OUT=$2; failed=0
try() { # name, seconds, command...
  local name=$1 limit=$2 code; shift 2
  "$@" > "$OUT/$name.log" 2>&1 & local pid=$!
  ( sleep "$limit"; kill -9 $pid 2>/dev/null ) & local guard=$!
  [ -n "$SHOT" ] && { sleep "$SHOT"; screencapture -x "$OUT/$name.png"; }
  wait $pid; code=$?; kill $guard 2>/dev/null
  # 137 is the time limit, which for the app itself means it was still running.
  echo "RESULT $name: exit $code, $(grep -c 'ERROR' "$OUT/$name.log") errors"
  grep -E 'Metal|Vulkan|OpenGL' "$OUT/$name.log" | head -2
  grep -E 'ERROR|WARNING|handle_crash|signal|DONE|FELL|BAD' "$OUT/$name.log" | sort | uniq -c | sort -rn | head -14
  grep -E '^(AT|TRIP)' "$OUT/$name.log" | tail -2
  [ $code = 0 ] || [ $code = 137 ] || failed=1
}
SHOT=25 try app 45 "$OUT/BLOODMOON.app/Contents/MacOS/BLOODMOON" --verbose
soak=(--path . --resolution 1280x720 --fixed-fps 60 -s res://tests/soak/random_play.gd --)
try play_yard 100 "$G" "${soak[@]}" 1 blackwood_yard 600 60
try play_ashford 100 "$G" "${soak[@]}" 2 ashford_block 600 60
GODOT_MTL_DISABLE_IMAGE_ATOMICS=1 try play_yard_plain_atomics 100 "$G" "${soak[@]}" 1 blackwood_yard 600 60
for f in "$HOME/Library/Logs/DiagnosticReports"/*.ips; do
  [ -f "$f" ] || continue
  cp "$f" "$OUT/"; echo "CRASH REPORT $(basename "$f")"
  python3 - "$f" <<'P'
import json, sys
text = open(sys.argv[1]).read().split("\n", 1); r = json.loads(text[1])
print(r.get("exception"), r.get("termination"), r.get("asi"))
images = r.get("usedImages", [])
for t in r.get("threads", []):
    if t.get("triggered"):
        for f in t["frames"][:25]:
            print("  ", images[f["imageIndex"]].get("name"), f.get("symbol", hex(f["imageOffset"])))
P
done
exit $failed

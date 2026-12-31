#!/bin/bash
# on_a_mac.sh <way> <godot> <folder with BLOODMOON.app>
# Opens or plays the game one way on a Mac and prints what happened. Everything goes to the
# log. Used by .github/workflows/bloodmoon-mac.yml.
WAY=$1; G=$2; OUT=$3; LOG="$OUT/$WAY.log"; limit=240
export SOAK_SHOTS=1
soak=(--path . --resolution 1280x720 --fixed-fps 60 -s res://tests/soak/random_play.gd -- 1 blackwood_yard 600 60)
case $WAY in
  app) limit=60; run=("$OUT/BLOODMOON.app/Contents/MacOS/BLOODMOON" --verbose) ;;
  *plain_atomics) export GODOT_MTL_DISABLE_IMAGE_ATOMICS=1; run=("$G" "${soak[@]}") ;;
  *) run=("$G" "${soak[@]}") ;;
esac
case $WAY in low*) export SOAK_LOW=1 ;; esac

"${run[@]}" > "$LOG" 2>&1 & pid=$!
start=$SECONDS
for at in 25 80 160 235; do
  while kill -0 $pid 2>/dev/null && [ $((SECONDS - start)) -lt $at ] && [ $((SECONDS - start)) -lt $limit ]; do sleep 1; done
  kill -0 $pid 2>/dev/null || break
  [ $((SECONDS - start)) -lt $limit ] || break
  echo "STILL RUNNING after $((SECONDS - start)) s: $(ps -o %cpu=,rss= -p $pid) (cpu, kB)"
  # What each busy thread is doing.
  sample $pid 2 -file "$OUT/sample_$at.txt" > /dev/null 2>&1
  awk '/^Call graph/{on=1} /^Total number/{on=0} on' "$OUT/sample_$at.txt" | grep -vE '^ *$' | cut -c1-170 | head -${LINES_OF_SAMPLE:-70}
done
[ $WAY = app ] && screencapture -x "$OUT/app.png" && sips -Z 900 -s format jpeg "$OUT/app.png" --out "$OUT/app.jpg" > /dev/null &&
  base64 -i "$OUT/app.jpg" | tr -d '\n' | fold -w 3000 | awk '{print "IMG app " NR-1 " " $0}'
kill -9 $pid 2>/dev/null && echo "STOPPED it after $((SECONDS - start)) s"
wait $pid 2>/dev/null; code=$?
echo "RESULT $WAY: exit $code after $((SECONDS - start)) s"
cut -c1-3100 "$LOG" | grep -v '^$' | awk '/^IMG/ || n++ < 160'
for f in "$HOME/Library/Logs/DiagnosticReports"/*.ips; do
  [ -f "$f" ] || continue
  echo "CRASH REPORT $(basename "$f")"
  python3 - "$f" <<'P'
import json, sys
text = open(sys.argv[1]).read().split("\n", 1); r = json.loads(text[1])
print(r.get("procName"), r.get("exception"), r.get("termination"), r.get("asi"))
images = r.get("usedImages", [])
for t in r.get("threads", []):
    if t.get("triggered"):
        for f in t["frames"][:30]:
            print("  ", images[f["imageIndex"]].get("name"), f.get("symbol", hex(f["imageOffset"])))
P
done
# 137 is this script stopping it, which is only right for the app.
[ $code = 0 ] || { [ $WAY = app ] && [ $code = 137 ]; }

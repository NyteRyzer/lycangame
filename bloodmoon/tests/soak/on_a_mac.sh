#!/bin/bash
# on_a_mac.sh <BLOODMOON.app> <folder to write in>
# Opens the finished app on a Mac for the first time, plays it with real key presses, and prints
# how long everything took, pictures of the screen and any crash report.
APP=$1; OUT=$2; LOG="$OUT/app.log"
"$APP/Contents/MacOS/BLOODMOON" > "$LOG" 2>&1 & pid=$!
start=$SECONDS; n=0
now() { echo $((SECONDS - start)); }
alive() { kill -0 $pid 2>/dev/null; }
picture() {
  n=$((n + 1)); screencapture -x "$OUT/s.png" && sips -Z 800 -s format jpeg -s formatOptions 60 "$OUT/s.png" --out "$OUT/s.jpg" > /dev/null &&
    base64 -i "$OUT/s.jpg" | tr -d '\n' | fold -w 3000 | awk -v t="${n}_$1" '{print "IMG " t " " NR-1 " " $0}'
}
until_seen() { # words in the log, seconds to wait
  while alive && ! grep -q "$1 on screen" "$LOG" && [ $(now) -lt $2 ]; do sleep 0.5; done
  if grep "$1 on screen" "$LOG"; then return 0; fi
  echo "NOT SEEN: $1 by $(now) s"; sample $pid 1 -file "$OUT/sample.txt" > /dev/null 2>&1
  awk '/^Call graph/{on=1} /^Total number/{on=0} on' "$OUT/sample.txt" | grep -E "in BLOODMOON" | cut -c1-170 | tail -25; return 1
}
key() { osascript -e "tell application \"System Events\" to key code $1" || echo "key press refused"; }
hold() { osascript -e "tell application \"System Events\"" -e "key down \"$1\"" -e "delay $2" -e "key up \"$1\"" -e "end tell"; }
if until_seen Menu 200; then
  sleep 1; picture menu
  if [ "$LOW_GRAPHICS" = true ]; then key 125; key 36; sleep 1; key 36; sleep 1; picture menu_low; key 53; sleep 1; key 126; fi  # Settings, Graphics, back
  echo "starting at $(now) s"; key 36; sleep 10; picture loading
  if until_seen AshfordBlock 420; then
    sleep 1; picture ashford
    for i in 1 2 3 4 5 6 7 8 9 10 11 12; do key 14; sleep 0.4; done; sleep 1; picture free
    hold w 2; echo "changing at $(now) s"; key 19; sleep 0.7; picture changing; sleep 3; picture hybrid
    hold w 2; key 20; sleep 4; picture wolf; key 53; sleep 1; picture paused
  fi
fi
alive && echo "STILL OPEN after $(now) s" || echo "IT CLOSED BY ITSELF before $(now) s"
kill $pid 2>/dev/null; sleep 2; kill -9 $pid 2>/dev/null; wait $pid 2>/dev/null; echo "RESULT exit $?"
grep -v '^$' "$LOG" | cut -c1-400 | head -${LINES_OF_LOG:-70}
grep -E 'ERROR|WARNING' "$LOG" | sort | uniq -c | sort -rn | head -15
for f in "$HOME/Library/Logs/DiagnosticReports"/*BLOOD*.ips; do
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
grep -q "AshfordBlock on screen" "$LOG"

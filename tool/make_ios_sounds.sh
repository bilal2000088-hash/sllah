#!/usr/bin/env bash
# يولّد نغمات إشعارات iOS من ملفات أندرويد.
# iOS يرفض نغمة إشعار أطول من 30 ثانية (ويشغّل الصوت الافتراضي)، ولا يدعم mp3 فيها.
set -euo pipefail
cd "$(dirname "$0")/.."
out=ios/Runner/Sounds
mkdir -p "$out"
for f in android/app/src/main/res/raw/*.mp3; do
  n=$(basename "$f" .mp3)
  trim="silenceremove=start_periods=1:start_threshold=-45dB:start_silence=0.15"
  len=$(ffmpeg -i "$f" -t 60 -af "$trim" -f null - 2>&1 | grep -o 'time=[0-9:.]*' | tail -1 | sed 's/time=//' | awk -F: '{print $1*3600+$2*60+$3}')
  fade=""
  if awk "BEGIN{exit !($len>29)}"; then fade=",afade=t=out:st=26.5:d=2.5"; fi
  ffmpeg -v error -y -i "$f" -vn -map_metadata -1 -af "$trim,atrim=end=29$fade" -ac 1 -ar 22050 -c:a adpcm_ima_qt "$out/$n.caf"
done

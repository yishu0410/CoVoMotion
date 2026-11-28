#!/bin/bash
# 按「保留段」精剪口播：只删停顿/口误，不改写台词、不重排观点顺序。
#
# 用法：
#   bash cut-by-segments.sh <SRC.mp4> "<保留段列表>" <OUT.mp4>
#   段列表格式：用空格分隔的 start-end（秒），例如：
#     "0-1.63 1.89-7.46 7.59-11.08 11.23-18.33"
#   段列表来自 silencedetect 或 detect-voice-segments.js 的结果。
#
# 输出后自动打印时长；请对照逐字稿复核台词完整性。
set -euo pipefail

SRC="${1:?usage: cut-by-segments.sh <SRC> <SEGS> <OUT>}"
SEGS="${2:?missing segment list, e.g. \"0-1.63 1.89-7.46\"}"
OUT="${3:?missing output path}"

read -ra arr <<< "$SEGS"
n=${#arr[@]}
if [ "$n" -lt 1 ]; then echo "empty segment list" >&2; exit 1; fi

vf=""; af=""; vlabels=""; alabels=""
i=0
for seg in "${arr[@]}"; do
  s="${seg%%-*}"
  e="${seg##*-}"
  if [ -z "$s" ] || [ -z "$e" ]; then echo "bad segment: $seg" >&2; exit 1; fi
  vf+="[0:v]trim=${s}:${e},setpts=PTS-STARTPTS[v${i}];"
  af+="[0:a]atrim=${s}:${e},asetpts=PTS-STARTPTS[a${i}];"
  vlabels+="[v${i}]"
  alabels+="[a${i}]"
  i=$((i+1))
done

FC="${vf}${vlabels}concat=n=${n}:v=1:a=0[v];${af}${alabels}concat=n=${n}:v=0:a=1[a]"

echo "segments=${n}  ${SEGS}" >&2
ffmpeg -y -loglevel error -i "$SRC" -filter_complex "$FC" \
  -map "[v]" -map "[a]" \
  -c:v libx264 -crf 18 -preset medium \
  -c:a aac -b:a 192k -movflags +faststart "$OUT"

echo "--- output ---" >&2
ffprobe -v error -show_entries format=duration:stream=width,height,r_frame_rate \
  -of default=noprint_wrappers=1 "$OUT" >&2
echo "$OUT"

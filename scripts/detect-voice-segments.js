#!/usr/bin/env node
/**
 * 短时能量分段：没有词级时间戳时，定位口播语音段，用于对齐字幕与精剪。
 *
 * 前置（先转成 16k 单声道 PCM）：
 *   ffmpeg -y -i SRC -vn -ac 1 -ar 16000 -c:a pcm_s16le /tmp/koubo_mono.wav
 *
 * 用法：
 *   node detect-voice-segments.js <mono.wav> [thresholdRatio=0.10] [minDur=0.15]
 *
 * 输出：JSON 数组 [{s, e, d}, ...]，s/e 单位为秒，d 为段长。
 * 阈值 = 最大帧能量 × thresholdRatio；环境底噪大时调高到 0.15~0.20。
 * 注意：混了配乐的音轨不可靠，务必对纯口播段单独检测。
 */
const fs = require('fs');

const file = process.argv[2];
const ratio = Number(process.argv[3] || 0.10);
const minDur = Number(process.argv[4] || 0.15);

if (!file) {
  console.error('usage: node detect-voice-segments.js <mono.wav> [thresholdRatio] [minDur]');
  process.exit(1);
}

const b = fs.readFileSync(file);
if (b.toString('ascii', 0, 4) !== 'RIFF') {
  console.error('not a RIFF/WAV file: ' + file);
  process.exit(1);
}

const n = (b.length - 44) / 2;
const sr = 16000, win = 800, hop = 400;
const frames = [];
for (let i = 0; i + win < n; i += hop) {
  let s = 0;
  for (let j = 0; j < win; j++) {
    const v = b.readInt16LE(44 + (i + j) * 2) / 32768;
    s += v * v;
  }
  frames.push({ t: i / sr, e: Math.sqrt(s / win) });
}

const mx = Math.max(...frames.map(f => f.e));
const th = mx * ratio;
const segs = [];
let cur = null;
for (const f of frames) {
  if (f.e > th) {
    if (!cur) cur = { s: f.t, e: f.t };
    else cur.e = f.t;
  } else if (cur) {
    if (cur.e - cur.s > minDur) segs.push(cur);
    cur = null;
  }
}
if (cur && cur.e - cur.s > minDur) segs.push(cur);

const out = segs.map(s => ({
  s: +s.s.toFixed(2),
  e: +s.e.toFixed(2),
  d: +(s.e - s.s).toFixed(2)
}));

console.error(`threshold=${th.toFixed(4)} max=${mx.toFixed(4)} segments=${out.length}`);
console.log(JSON.stringify(out));

# 02 · 转写定题、口播精剪、3D 开场与 ffmpeg 合成

> 从原片到「3D 主题开场 + 精剪口播」中间版。**台词一字不改，数据一字不造**。

## 0. 前置变量

沿用 `SKILL.md` §1.2：`SRC` / `OUT_DIR` / `TOOLS_DIR` / `TITLE` / `SUBTITLE` / `TAGLINE` / `PORTRAIT` / `INTRO_SEC`(5) / `FPS`(30) / `W`(1080) / `H`(1920)。
另有：`KEEP`（保留段数组，如 `0-1.63 1.89-7.46 7.59-11.08 11.23-18.33`）、`MUSIC`（配乐 wav）。

字体准备（ffmpeg `drawtext` 用）：

```bash
cp "/System/Library/Fonts/STHeiti Medium.ttc" /tmp/heiti.ttc
```

---

## 1. 转写与定题

用音频转写工具（或本地 `video-transcribe-local` 技能）取逐字稿。拿到后：

| 产物 | 规则 |
| --- | --- |
| `TITLE` | ≤12 字中文，来自逐字稿主题，如「一稿八剪」 |
| `SUBTITLE` | ≤40 字符短句/英文，如 `ONE SCRIPT, EIGHT VIDEOS` |
| `TAGLINE` | ≤24 字定位句，如「口播一稿 · 八种风格 · 自媒体工作台」 |
| `ACCENT` | 默认 `#d4af37` |

**禁止**从主题凭空编造数字、指标、客户名。逐字稿同时用于阶段 6 的字幕与数据卡片文案。

---

## 2. 口播精剪

### 2.1 定位停顿

```bash
ffmpeg -hide_banner -i "$SRC" -af "silencedetect=noise=-38dB:d=0.12" -f null - 2>&1 \
  | grep -E "silence_start|silence_end"
```

### 2.2 无词级时间戳时的能量分段

`silencedetect` 在混了配乐的音轨上不可靠；对**纯口播段**单独做短时能量分析：

```bash
ffmpeg -y -loglevel error -i "$SRC" -vn -ac 1 -ar 16000 -c:a pcm_s16le /tmp/koubo_mono.wav
node "$SKILL_DIR/scripts/detect-voice-segments.js" /tmp/koubo_mono.wav
```

输出语音段 `s/e/d`，用来切分字幕句子边界。

### 2.3 `trim/concat` 精剪

只删停顿、口头禅、口误、重复；**保留原观点顺序与全部有效台词**。示例（4 段保留）：

```bash
ffmpeg -y -loglevel error -i "$SRC" -filter_complex "\
[0:v]trim=0:1.63,setpts=PTS-STARTPTS[v0];\
[0:v]trim=1.89:7.46,setpts=PTS-STARTPTS[v1];\
[0:v]trim=7.59:11.08,setpts=PTS-STARTPTS[v2];\
[0:v]trim=11.23:18.33,setpts=PTS-STARTPTS[v3];\
[v0][v1][v2][v3]concat=n=4:v=1:a=0[v];\
[0:a]atrim=0:1.63,asetpts=PTS-STARTPTS[a0];\
[0:a]atrim=1.89:7.46,asetpts=PTS-STARTPTS[a1];\
[0:a]atrim=7.59:11.08,asetpts=PTS-STARTPTS[a2];\
[0:a]atrim=11.23:18.33,asetpts=PTS-STARTPTS[a3];\
[a0][a1][a2][a3]concat=n=4:v=0:a=1[a]" \
  -map "[v]" -map "[a]" -c:v libx264 -crf 18 -preset medium \
  -c:a aac -b:a 192k -movflags +faststart /tmp/koubo_cut.mp4
```

段数变化时 `n=` 与 `[vN]/[aN]` 数量要同步。用 `scripts/cut-by-segments.sh` 可自动生成整条命令。

```bash
bash "$SKILL_DIR/scripts/cut-by-segments.sh" "$SRC" "0-1.63 1.89-7.46 7.59-11.08 11.23-18.33" /tmp/koubo_cut.mp4
```

核验时长：`ffprobe -v error -show_entries format=duration -of default=noprint_wrappers=1 /tmp/koubo_cut.mp4`。
本项目：18.5s → 17.8s。

---

## 3. 人物静帧

从口播里挑**面部清晰、无闭眼、无大动作**的一帧：

```bash
ffmpeg -y -loglevel error -ss 2.0 -i "$SRC" -vf "scale=540:960:flags=lanczos" \
  -frames:v 1 "$PORTRAIT"
```

尺寸按开场主卡（540×960）走，避免放大糊化。

---

## 4. 自制 3D 主题开场

### 4.1 HTML 模板

复制 `assets/intro-3d.html` 到 `$TOOLS_DIR/intro-3d.html`，替换占位符：

| 占位符 | 替换为 |
| --- | --- |
| `{{TITLE_CHARS}}` | 主标题拆成 `<span class="char">字</span>` 序列 |
| `{{PORTRAIT_URL}}` | `PORTRAIT` 的 `file://` URL（中文路径需 percent-encode） |
| `{{INTRO_SEC}}` | `window.motionDuration = 5` |
| `{{ACCENT}}` | 强调色，替换 CSS 里 `212,175,55` 与 `#d4af37` |

替换后自检：`grep -n '{{' "$TOOLS_DIR/intro-3d.html"` 应无输出。

> 模板结构：深色径向背景 + 透视网格 + 4 张环绕玻璃卡片 + 人物主卡 + 标题逐字 `rotateX` 翻入 + 结尾主卡推进并淡出到黑，供 `xfade` 过渡。动画由 `window.renderFrame(frame)` 驱动，**seek-safe**。

### 4.2 逐帧渲染

复制 `assets/render_intro.js`，填 `{{HTML_PATH}}` / `{{OUT_FRAMES}}` / `{{CHROME}}` / `{{TOTAL_FRAMES = INTRO_SEC * FPS}}`。

```bash
mkdir -p /tmp/intro_frames; rm -f /tmp/intro_frames/*.png
NODE_PATH="$NODE_MODULES" "$NODE_BIN" "$TOOLS_DIR/render_intro.js" 0,60,120,149   # 先测关键帧
# 用图片查看工具确认标题完整、人物可见、无截断，再渲染全序列
NODE_PATH="$NODE_MODULES" "$NODE_BIN" "$TOOLS_DIR/render_intro.js" > /tmp/intro_render.log 2>&1
```

> `NODE_MODULES` / `NODE_BIN` / `CHROME` 见 `04-environment.md`。渲染 150 帧约 1 分钟，长任务用后台执行。

### 4.3 副标题 / 小字用 `drawtext` 叠加

> ⚠️ **坑**：无头浏览器渲染中文长文本（`letter-spacing`）会**丢字符**。副标题与 Tagline 不放进 HTML，改用 ffmpeg 叠加。

```bash
ffmpeg -y -loglevel error -framerate "$FPS" -i /tmp/intro_frames/f%04d.png -vf "\
drawtext=fontfile=/tmp/heiti.ttc:text='{{SUBTITLE}}':fontsize=30:fontcolor=0xE0B968:\
x=(w-text_w)/2:y=280:enable='between(t,1.4,4.5)',\
drawtext=fontfile=/tmp/heiti.ttc:text='{{TAGLINE}}':fontsize=23:fontcolor=0xE2E8F0:\
x=(w-text_w)/2:y=342:enable='between(t,1.8,4.5)'" \
  -c:v libx264 -crf 18 -pix_fmt yuv420p -t "$INTRO_SEC" /tmp/intro_final.mp4
```

中文 `text` 含 `·`、逗号等可正常渲染；`letter-spacing` 问题只出现在 HTML 内。先用静帧测试一次：

```bash
ffmpeg -y -loglevel error -f lavfi -i "color=c=0x05070a:s=${W}x${H}:d=1" \
  -vf "drawtext=fontfile=/tmp/heiti.ttc:text='{{TAGLINE}}':fontsize=24:fontcolor=0xE2E8F0:x=(w-text_w)/2:y=760" \
  -frames:v 1 /tmp/drawtext_test.png
```

### 4.4 核验

```bash
ffmpeg -y -loglevel error -ss 2.5 -i /tmp/intro_final.mp4 -frames:v 1 /tmp/intro_check.png
```

检查：标题四字完整、副标题/小字无截断、人物照片正常、文字位置无重叠。

---

## 5. 合成中间版

`INTRO_SEC=5` 时 `xfade offset = 4.6`、`adelay = 4600`；泛化：`OFFSET = INTRO_SEC - 0.4`、`DELAY_MS = INTRO_SEC * 1000`。

```bash
ffmpeg -y -loglevel error \
  -i /tmp/intro_final.mp4 -i /tmp/koubo_cut.mp4 -i "$MUSIC" -filter_complex "\
[0:v][1:v]xfade=transition=fade:duration=0.4:offset=4.6[v];\
[2:a]atrim=0:5,asetpts=PTS-STARTPTS,\
volume='if(lt(t,4.3),1,max(0,(5-t)/0.7))':eval=frame,\
aformat=sample_rates=44100:channel_layouts=stereo[music];\
[1:a]aformat=sample_rates=44100:channel_layouts=stereo,adelay=4600|4600[koubo_a];\
[music][koubo_a]amix=inputs=2:duration=longest:normalize=0[a]" \
  -map "[v]" -map "[a]" -c:v libx264 -crf 18 -preset medium \
  -c:a aac -b:a 192k -movflags +faststart "$OUT_DIR/口播开场_精剪版.mp4"
```

要点：
- 开场人物静帧**溶解**到真人视频，不硬切。
- 配乐只在开场出现，口播接入前 0.7s 淡出，避免压人声。
- `amix normalize=0`，防止整体音量被自动拉低。

---

## 6. 备选路线：模板原生开场横屏转竖屏

仅当阶段 3 判定模板参数**生效**时使用（1920×1080 横屏 → 1080×1920 竖屏，同帧模糊填充，画面居中）：

```bash
ffmpeg -y -loglevel error -i "$INSTANCE/video-v1.mp4" -filter_complex "\
[0:v]split[base][bg];\
[bg]scale=${W}:${H}:force_original_aspect_ratio=increase,crop=${W}:${H},\
gblur=sigma=25,eq=brightness=-0.10[bgb];\
[base]scale=${W}:608:flags=lanczos[scaled];\
[bgb][scaled]overlay=0:656,fps=${FPS}[v]" \
  -map "[v]" -an -c:v libx264 -crf 18 -pix_fmt yuv420p -t 10 /tmp/intro_vertical_clean.mp4
```

> 本项目曾尝试在此之上用 `drawbox + drawtext` 覆盖主题文案，结果遮罩明显、与残留默认字重叠、画面发脏，**已放弃**。这正是改走自制 3D 开场的原因。

---

## 7. 阶段核验

- [ ] `ffprobe` 中间版：`${W}×${H}` / `${FPS}` / 时长 = `INTRO_SEC + 精剪时长`
- [ ] 抽 2.5s（开场）、4.8s（过渡）、8s（口播）三帧：无黑帧、无叠层、人物清晰
- [ ] 分段音量（2s / 6s / 12s / 19s）均有输出
- [ ] 台词对照逐字稿，无改写、无补造

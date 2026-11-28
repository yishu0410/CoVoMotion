---
name: koubo-motion-visual-pack
description: 口播视频「Motion 模板风格 3D 开场 + 精剪 + 同步字幕 + 数据卡片可视化」全流程技能包。当用户给出一条真人竖屏口播原片并附带 .motion 模板，或要求「按某 Motion 模板风格剪口播」「做 3D 切入开场」「开场要匹配我的文案并融合人物」「给视频配字幕 + 可视化动画 + 数据图表 + 卡片模式」时使用。串起 MotionGit 模板验签解析、音频转写、口播精剪、自制 3D 主题开场（人物静帧融合）、ffmpeg 合成与 HyperFrames 字幕/数据面板渲染，产出成片并保留可编辑工程。触发词：按 Motion 模板剪口播、3D 口播开场、主题开场融合人物、一稿八剪、口播数据可视化、字幕卡片版、口播包装全流程。注意：若用户只丢一条口播说「帮我剪」且未提 Motion/3D 开场/数据卡片，改走 koubo-auto-edit（ChatCut 路线）。
agent_created: true
version: 1.0.0
display_name: 口播视频 · 3D 开场与数据可视化全流程
---

# 口播视频 · 3D 开场与数据可视化全流程

> 把「一条竖屏真人原片 + 一个 `.motion` 风格模板」做成 **主题 3D 开场（融合人物）→ 精剪口播 → 同步字幕 + 数据卡片 + 可视化动画** 的成片，并保留可编辑工程与制作记录。
>
> 本流程是**本地 ffmpeg + HyperFrames 路线**，不依赖 ChatCut、不联网付费、不改写台词、不编造数据。所有视觉层可回到 HTML 工程里改。

---

## 0. 路由判断

| 用户输入 | 走哪个 |
| --- | --- |
| 口播原片 + `.motion` 模板，要求「按这个风格剪」 | ✅ 本技能 |
| 口播原片 + 明确要「3D 切入开场 / 开场匹配我的文案 / 结合我的人物」 | ✅ 本技能 |
| 已有成片，要求「配字幕 + 可视化动画 + 数据图表 + 卡片模式」 | ✅ 本技能（从阶段 6 进入） |
| 只丢一条口播说「帮我剪」，未提模板/开场/数据卡片 | ❌ 走 `koubo-auto-edit` |
| 要求用 ChatCut 工程、云端数字人、文生视频 | ❌ 走对应专用技能 |

> **本技能与 `koubo-auto-edit` 的区别**：那个是「ChatCut 内教学风格精剪 + B-roll」，这个是「Motion 风格 3D 片头 + ffmpeg 精剪 + HyperFrames 数据可视化」。触发词不要混。

---

## 1. 输入 / 输出契约

### 1.1 输入

| 项 | 必需 | 说明 |
| --- | --- | --- |
| `SRC` | ✅ | 竖屏口播原片绝对路径，含人声；常见 1080×1920 / 30fps |
| `MOTION` | ◐ | `.motion` 模板；仅做阶段 6 可视化时可省略 |
| 主题文案 | ◐ | 若不给，从转写稿提炼（见阶段 2） |

### 1.2 变量表（**所有命令与模板都用这些占位符，禁止硬编码本期路径**）

| 变量 | 默认值 / 来源 | 含义 |
| --- | --- | --- |
| `PROJECT_DIR` | 当前工作区根目录 | 项目空间 |
| `TOOLS_DIR` | `$PROJECT_DIR/.motion-tools` | 私有工具与开场工程目录 |
| `HF_DIR` | `$PROJECT_DIR/hyperframes-口播可视化` | HyperFrames 工程目录 |
| `OUT_DIR` | `$PROJECT_DIR/成片` | 交付目录 |
| `TITLE` | 从转写稿提炼，≤12 字 | 主标题（中文，逐字翻入） |
| `SUBTITLE` | ≤40 字符 | 英文/短副标题 |
| `TAGLINE` | ≤24 字 | 底部小字定位句 |
| `ACCENT` | `#d4af37` | 强调色（金） |
| `INTRO_SEC` | `5` | 开场时长（秒） |
| `FPS` | `30` | 帧率，跟随原片 |
| `W` / `H` | `1080` / `1920` | 成片分辨率，跟随原片 |
| `DURATION` | 实测 | 最终成片总时长 |
| `PORTRAIT` | `$OUT_DIR/人物静帧.png` | 从原片抽的人物静帧 |

### 1.3 输出

| 产物 | 路径 |
| --- | --- |
| ① 精剪 + 3D 开场中间版 | `$OUT_DIR/口播开场_精剪版.mp4` |
| ② 最终成片（字幕 + 数据卡片 + 动画） | `$OUT_DIR/口播可视化_字幕数据卡片版.mp4` |
| ③ 可编辑 HyperFrames 工程 | `$HF_DIR/index.html`（改文案/配色/时间轴即重渲） |
| ④ 3D 开场可编辑源 | `$TOOLS_DIR/intro-3d.html` + `render_intro.js` |
| ⑤ 制作记录 | `$OUT_DIR/制作记录/`（inputs / plan / 配乐授权 / 渲染回执） |

---

## 2. 硬规则（不可协商）

- [ ] **保留原人声、原观点顺序、原台词**；精剪只删停顿/口头禅/口误/重复，不改写、不补造、不配音替换。
- [ ] **数据只能来自原片或用户给定材料**；卡片里的数字、指标、名称不得凭空生成。
- [ ] **开场文案必须匹配口播主题**，且主卡片要嵌入**本人**静帧，不能只用模板默认文案。
- [ ] **人物面部不被数据面板遮挡**：面板一律置于下巴以下（竖屏 `top ≥ 830px`），用快照逐帧确认。
- [ ] `.motion` 模板**先验签再运行**；只提取白名单文件，不解包 `personal/`、`content/`、`release.bin`、`core.enc`。
- [ ] 每个阶段产物都落盘可回溯；**不以「预览帧正常」代替「编码成片正常」**。
- [ ] 最终交付前完成第 6 节核验清单，未经核验不输出「完成」。
- [ ] 项目空间根目录保留 `agents.md` 与 `memory.md`（用户约定）。
- [ ] 长任务（渲染/批量）用后台执行 + 日志重定向，避免单条命令超时被杀。

---

## 3. 关键决策树

```
拿到 .motion 模板
├─ 阶段 1：验签 → start --summary → read params.schema.json / guide.json
├─ 阶段 3：按 inputs.json 走 check-params → plan → preview --time X
│
└─ 抽 3 个时间点预览帧，逐字核对画面文案
   ├─ ✅ 画面显示自定义 TITLE/SUBTITLE → 用模板原生开场（横屏转竖屏，见 02 文档）
   └─ ❌ 仍显示模板默认文案（本项目实测：参数不生效）
      → 不要在成片上硬叠文案（会与残留字重叠、画面发脏）
      → 改走「自制 3D 主题开场」：assets/intro-3d.html（阶段 4）
```

> 本项目实测结论：`cool-3d-intro@1.0.0` 的 `title / subtitle / accentColor` 在 `preview` 与 `render` 中均未生效。**先验证、再决定**，不要默认模板参数可用。

---

## 4. 七阶段流水线

| # | 阶段 | 关键动作 | 主要产物 | 详细文档 |
| --- | --- | --- | --- | --- |
| 1 | 模板解析与验签 | 解压白名单、SHA-256 验签、`start --summary`、读 schema/guide | `$TOOLS_DIR/` | `references/01-motion-template.md` |
| 2 | 转写与定题 | 转写原片 → 提炼 `TITLE/SUBTITLE/TAGLINE` → 定主题 | 逐字稿 + 变量表 | `references/02-ffmpeg-pipeline.md` §2.1 |
| 3 | 模板能力验证 | `check-params` → `plan` → 多时间点 `preview` → 判断决策树 | `inputs.json` / `plan-v1.json` | `references/01-motion-template.md` |
| 4 | 口播精剪 + 3D 开场 | 静音检测 → `trim/concat` 精剪；抽人物静帧；自制 3D 开场逐帧渲染 | `koubo_cut.mp4` / `intro_final.mp4` | `references/02-ffmpeg-pipeline.md` |
| 5 | 合成中间版 | `xfade` 溶解过渡 + 配乐淡出 + 双轨混音 | `口播开场_精剪版.mp4` | `references/02-ffmpeg-pipeline.md` |
| 6 | HyperFrames 可视化 | 拆静音视频 + 独立音轨 → 写 composition → lint/validate/snapshot → render | 最终成片 + 可编辑工程 | `references/03-hyperframes-layer.md` |
| 7 | 核验与归档 | 抽帧、音频分段、参数核对、记录归档、交付 | 制作记录 | 本文件 §6 |

> 环境路径、浏览器包装脚本、字体、磁盘与沙箱坑位统一见 `references/04-environment.md`，**开工前先读**。

---

## 5. 各阶段命令骨架

> 完整可复制命令与参数在对应 reference；下面只保留主干，避免主文件膨胀。

**① 建私有工具目录并验签**

```bash
mkdir -p "$TOOLS_DIR/assistant"
# 只取 00-START-HERE.md / README.md / assistant/{motion.mjs,guide.json,BUILD.json,THIRD-PARTY-NOTICES.txt}
shasum -a 256 "$TOOLS_DIR/assistant/motion.mjs"   # 对照官网固定元数据，拒绝跳转或不匹配
cd "$TOOLS_DIR" && node assistant/motion.mjs start "$MOTION" --summary
```

**② 转写 + 定题**

用音频转写工具取逐字稿与时间信息 → 提炼主题 → 填 `TITLE / SUBTITLE / TAGLINE / ACCENT`。
无词级时间戳时，用 `scripts/detect-voice-segments.js` 做短时能量分段辅助对齐字幕。

**③ 能力验证**

```bash
cd "$TOOLS_DIR"
node assistant/motion.mjs read "$MOTION" params.schema.json
node assistant/motion.mjs run "$MOTION" doctor
node assistant/motion.mjs new "$MOTION"                      # 记下 INSTANCE 路径
# 写 INSTANCE/inputs.json（见 assets/inputs.example.json）
node assistant/motion.mjs run "$MOTION" --instance "$INSTANCE" check-params --inputs inputs.json
node assistant/motion.mjs run "$MOTION" --instance "$INSTANCE" plan --inputs inputs.json --out plan-v1.json
node assistant/motion.mjs run "$MOTION" --instance "$INSTANCE" preview --plan plan-v1.json --out preview-t6 --time 6
```

**④ 精剪 + 3D 开场**

```bash
# 精剪：silencedetect 定位 → trim/concat 删停顿（scripts/cut-by-segments.sh）
# 静帧：从原片抽一帧清晰人像 → PORTRAIT
# 开场：把 assets/intro-3d.html 的变量替换后，用 assets/render_intro.js 逐帧渲染
NODE_PATH=... node "$TOOLS_DIR/render_intro.js"            # 输出 PNG 序列 → /tmp/intro_frames
# 副标题/小字用 ffmpeg drawtext 叠加（HTML 内长文本会丢字符，见 02 文档坑位）
```

**⑤ 合成中间版**

```bash
# intro_final.mp4 (5s) + koubo_cut.mp4 → xfade fade 0.4s @ offset=INTRO_SEC-0.4
# music.wav 前 INTRO_SEC 秒并在接入前 0.7s 淡出；口播音轨 adelay=INTRO_SEC*1000
```

**⑥ HyperFrames 可视化**

```bash
cd "$PROJECT_DIR"
HYPERFRAMES_SKIP_SKILLS=1 npx --no-install hyperframes init "$HF_DIR" \
  --resolution portrait --video "$OUT_DIR/口播开场_精剪版.mp4" --skip-transcribe --non-interactive
cd "$HF_DIR"
ffmpeg -i "口播开场_精剪版.mp4" -c:v copy -an a-roll-silent.mp4     # 静音视频
ffmpeg -i "口播开场_精剪版.mp4" -vn -c:a aac -b:a 192k voice.m4a   # 独立音轨
# 用 assets/composition-template.html 生成 index.html
npx --no-install hyperframes lint
npx --no-install hyperframes validate
npx --no-install hyperframes snapshot --at 7.5,10.5,16,20.5,21.8 --no-end --json
npx --no-install hyperframes render --no-browser-gpu --output "$OUT_DIR/口播可视化_字幕数据卡片版.mp4"
```

**⑦ 核验**：见 §6。

---

## 6. 交付前核验清单

- [ ] `ffprobe` 成片：`W×H` / `FPS` / `DURATION` / 文件大小符合预期
- [ ] 抽帧检查：开场帧（标题完整）、过渡帧（无黑帧/突兀）、口播帧（人物完整）、面板帧（面部露出）、CTA 帧
- [ ] 字幕与面板**不重叠**，卡片文字**不截断**，中文**不丢字符**
- [ ] 分段音量检测（如 2s / 7s / 12s / 19s）均有输出，无整段静音
- [ ] `lint` 0 error、`validate` 0 error 0 warning
- [ ] 台词与数字已对照逐字稿复核，无改写、无编造
- [ ] 制作记录归档（inputs / plan / 配乐授权 / 渲染回执）
- [ ] 用 `present_files` 交付最终成片，并说明可编辑工程路径

---

## 7. 坑位速查

| 现象 | 原因 | 解法 | 详见 |
| --- | --- | --- | --- |
| 模板预览/成片仍是默认文案 | 模板 `renderFrame` 未应用 inputs | 先验证；不生效改自制 3D 开场，**别硬叠文案** | 01 / 02 |
| headless shell GPU 崩溃 | 沙箱与 GPU 进程冲突 | 包装脚本加 `--no-sandbox`；HF 再加 `--no-browser-gpu` | 04 |
| 系统 Chrome 被拦 | 修改 `CodeResources`/`RLZ` 触发沙箱 | 用随包 headless shell + 包装脚本 | 04 |
| HTML 长文本丢字符 | `letter-spacing` + 无头渲染 | 副标题/小字改用 ffmpeg `drawtext` | 02 |
| 中文字体 lint 报错 | 缺 `@font-face` | 加 `src: local("PingFang SC")` 等声明 | 03 |
| 顶栏文字对比度警告 | 灰字偏暗 | 提亮到 `#f1f5f9` / `#ffe6a8`；装饰字标 `data-layout-ignore` | 03 |
| 面板遮住人物眼睛 | 面板位置过高 | 竖屏 `top` 迭代到 `830px`，快照逐帧确认 | 03 |
| 卡片文字挤成两行 | 列宽不足 | 改 2 列 4 行 + `white-space:nowrap` + 缩字号 | 03 |
| 磁盘不足 / 陈旧锁 | 临时帧与 `.lock` 残留 | 先清 `/tmp` 帧与 `~/.hyperframes/config.json.lock` | 04 |
| 渲染退出报沙箱拦截 | 退出时写配置文件被拦 | **产物已正常落盘**，检查文件即可，不必重渲 | 04 |
| 单条命令被 SIGTERM | >2 分钟超时 | 后台执行 + 日志重定向 | 04 |

---

## 8. 资产清单

| 文件 | 用途 | 需替换的占位符 |
| --- | --- | --- |
| `assets/intro-3d.html` | 深色 3D 玻璃卡片开场（人物融合 + 逐字翻入） | `{{TITLE_CHARS}}` `{{PORTRAIT_URL}}` `{{INTRO_SEC}}` `{{ACCENT}}` |
| `assets/render_intro.js` | puppeteer 逐帧渲染 `window.renderFrame(n)` | `{{HTML_PATH}}` `{{OUT_FRAMES}}` `{{CHROME}}` `{{TOTAL_FRAMES}}` |
| `assets/composition-template.html` | HyperFrames 字幕 + 数据面板合成模板 | `{{DURATION}}` `{{CAP_GROUPS}}` `{{PANEL_GROUPS}}` `{{CTA_*}}` |
| `assets/composition-example.html` | 上述模板的**实测通过完整实例**（本项目一稿八剪版，无绝对路径） | 直接改文案/时间轴即可复用 |
| `assets/inputs.example.json` | Motion 模板参数样例 | `{{TITLE}}` `{{SUBTITLE}}` `{{ACCENT}}` |
| `assets/chrome-wrapper.sh` | Motion 渲染浏览器包装 | `{{HEADLESS_SHELL}}` |
| `assets/hf-chrome-wrapper.sh` | HyperFrames 渲染浏览器包装 | `{{HEADLESS_SHELL}}` |
| `scripts/detect-voice-segments.js` | 短时能量分段，无词级时间戳时对齐字幕 | 命令行传 wav 路径 |
| `scripts/cut-by-segments.sh` | 按保留段 `trim/concat` 精剪 | 命令行传 SRC / 段列表 / 输出 |
| `scripts/scaffold.sh` | 一键建项目骨架 | 命令行传 `PROJECT_DIR` |
| `references/01~04` | 四段流程的完整命令、契约与坑位 | — |

> 模板里的 `{{...}}` 一律是**纯文本占位符**，替换后不留残留；替换完用 `grep -R '{{' ` 自检。

---

## 9. 复用时的最小改动

新项目只需改 5 处：`SRC`、`MOTION`、`TITLE/SUBTITLE/TAGLINE`、字幕时间轴 `CAPS`、数据面板文案 `PANELS`。
**配色、动效、版式、渲染与核验流程全部沿用**；只有人物面部位置和原片时长变化时才需重新快照调面板 `top`。

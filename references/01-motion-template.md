# 01 · `.motion` 模板解析、验签与能力验证

> 目标：安全地读取模板真实能力，判断**能不能直接用它做主题开场**。原则：**先验签、后运行；先验证参数、后决定路线**。

## 1. 安全边界（动手前必读）

- 保留原始 `.motion` 不动，另建私有工具目录 `$TOOLS_DIR`。
- **只提取白名单文件**：`00-START-HERE.md`、`README.md`、`assistant/motion.mjs`、`assistant/guide.json`、`assistant/BUILD.json`、`assistant/THIRD-PARTY-NOTICES.txt`。
- **禁止**解包或读取 `personal/`、`content/`、`release.bin`、`core.enc`；不要导出 Key、不要索取供应商 Key、不要自动扩权。
- 验签对象只有 `assistant/motion.mjs`，对照**固定官网元数据** `https://motiongit.cn/assets/motion-runtimes/1.0.0-rc.59.json`：
  - 用 `curl -sS --noproxy '*' --max-time 25 -D "$TOOLS_DIR/meta.headers" -o "$TOOLS_DIR/meta.json" <URL>`（`--noproxy '*'` 绕开本机死代理 `127.0.0.1:61617`）。
  - 检查响应头**无 3xx 跳转**，再比对 `SHA-256` 与字节数，任一不匹配即停止。
  - 本项目实测：`898025` 字节，`SHA-256` 前缀 `77dfe906…c6`。
- Node.js 22+ 即可，无需全局安装 MotionGit、无需粘贴 Key、无需登录。

```bash
mkdir -p "$TOOLS_DIR/assistant"
ditto -x -k "$MOTION" /tmp/motion_probe            # 临时探查目录
cp /tmp/motion_probe/00-START-HERE.md /tmp/motion_probe/README.md "$TOOLS_DIR/"
cp /tmp/motion_probe/assistant/{motion.mjs,guide.json,BUILD.json,THIRD-PARTY-NOTICES.txt} "$TOOLS_DIR/assistant/"
shasum -a 256 "$TOOLS_DIR/assistant/motion.mjs"; wc -c < "$TOOLS_DIR/assistant/motion.mjs"
curl -sS --noproxy '*' --max-time 25 -D "$TOOLS_DIR/meta.headers" -o "$TOOLS_DIR/meta.json" \
  "https://motiongit.cn/assets/motion-runtimes/1.0.0-rc.59.json"
# 人工/脚本比对 meta.json 中的 sha256 与 size，并确认 meta.headers 无 3xx
```

## 2. 读取真实能力

```bash
cd "$TOOLS_DIR"
node assistant/motion.mjs start "$MOTION" --summary                       # 能力摘要
node assistant/motion.mjs read "$MOTION" params.schema.json > params.schema.json
node assistant/motion.mjs read "$MOTION" guide.json        > template.guide.json
node assistant/motion.mjs run  "$MOTION" doctor                          # 渲染依赖预检
node -e "const j=require('./assistant/guide.json'); console.log(Object.keys(j.templateApi.examples))"
```

从 `params.schema.json` 记录：**输入槽清单、类型、字数上限、是否有视频/图片输入槽**。
本项目实测 `cool-3d-intro@1.0.0`：仅 `title`（≤12 字）、`subtitle`（≤40 字符）、`accentColor`；**无视频/图片输入槽**；10 秒固定横屏 1920×1080 @60fps。
→ 结论：它只能做片头，**做不了「结合人物」**，人物融合必须自己实现（阶段 4）。

## 3. 制作实例与参数验证

```bash
cd "$TOOLS_DIR"
node assistant/motion.mjs new "$MOTION"                # 输出 INSTANCE 路径，记下来
# 写 $INSTANCE/inputs.json（见 assets/inputs.example.json）
node assistant/motion.mjs run "$MOTION" --instance "$INSTANCE" check-params --inputs inputs.json
node assistant/motion.mjs run "$MOTION" --instance "$INSTANCE" plan --inputs inputs.json --out plan-v1.json
node assistant/motion.mjs run "$MOTION" --instance "$INSTANCE" preview --plan plan-v1.json --out preview-v1
node assistant/motion.mjs run "$MOTION" --instance "$INSTANCE" preview --plan plan-v1.json --out preview-t6 --time 6
node assistant/motion.mjs run "$MOTION" --instance "$INSTANCE" render  --plan plan-v1.json --out video-v1.mp4
```

> 渲染浏览器务必按 `references/04-environment.md` 配置包装脚本，否则 GPU 进程崩溃。

**多时间点抽帧核对**（这一步决定后面走哪条路线）：

```bash
for t in 1 3 6 9.5; do
  node assistant/motion.mjs run "$MOTION" --instance "$INSTANCE" \
    preview --plan plan-v1.json --out "preview-t$t" --time "$t"
done
```

用图片查看工具逐字读出每个时间点的主标题/副标题。

## 4. 决策：模板参数是否生效

| 观察 | 路线 |
| --- | --- |
| 预览帧显示自定义 `TITLE / SUBTITLE` | ✅ 直接用模板原生开场。横屏转竖屏的模糊填充方案见 `02-ffmpeg-pipeline.md` §6 |
| 仍是模板默认文案（本项目：`3D 口播开场 / CINEMATIC INTRO`） | ❌ 参数未生效 → **改走自制 3D 主题开场**（阶段 4） |

**本项目实测结论**：`title / subtitle / accentColor` 在 `preview` 与 `render` 中**均未生效**，画面始终是默认文案（`plan-v1.json` 里 `userInputs` 已正确写入，说明是模板 `renderFrame` 未应用）。

> ⚠️ **不要在成片上硬叠自定义文案**：残留默认字会与新文案重叠、遮罩发脏。本项目试过并已放弃覆盖，保留模板原生画面作为对比版。要主题文案就按同风格重制开场。

## 5. 配乐（可选，免费额度）

```bash
cd "$TOOLS_DIR"
node assistant/motion.mjs api "$MOTION" status
# 写 $INSTANCE/music-request.json（字段见 assets/music-request.example.json）
node assistant/motion.mjs api "$MOTION" music-prepare \
  "$INSTANCE/music-request.json" "$INSTANCE/music-v1"
```

`music-request.json` 只接受以下字段（`duration_s` 必须是**数字**，字段不可臆造）：

```json
{
  "duration_s": 10,
  "language": "zh-CN",
  "template_category": "technology",
  "template_style": "3D cinematic intro, confident",
  "text": "科技感开场，节奏干净，不要人声，不要紧张感。"
}
```

产出 `music-v1/background.wav` + `prepared-music.json` / `recommendation.json`（授权记录），**必须归档到 `$OUT_DIR/制作记录/`**。
免费图/视频查找、贴纸、音乐库为 0 积分，每账号默认每日 30 次请求；次数不足不提示充值。已授权免费能力不要说成不可用。

## 6. 制作记录归档

```bash
mkdir -p "$OUT_DIR/制作记录"
cp "$INSTANCE/inputs.json" "$INSTANCE/plan-v1.json" "$INSTANCE/video-v1.mp4.json" \
   "$INSTANCE/music-v1/prepared-music.json" "$INSTANCE/music-v1/recommendation.json" \
   "$OUT_DIR/制作记录/"
```

## 7. 常见失败

| 报错 / 现象 | 处理 |
| --- | --- |
| `curl` 连 `127.0.0.1:61617` 失败 | 加 `--noproxy '*'` 绕开死代理 |
| 官网元数据 3xx 跳转 | 拒绝，不跟随 |
| `doctor` 磁盘余量不足 / 陈旧锁 | 见 `04-environment.md` 清理步骤 |
| `invalid_music_recommendation` | 检查 `duration_s` 为数字、字段与 examples 完全一致；本地修正，勿换付费生成 |
| `daily_request_limit_exceeded` (429) | 等 `resets_at`，不提示充值 |
| `disabled` / `scope_denied` | 如实说明当前可用性/权限，不擅自换供应商、不冒充成功 |
| 浏览器 GPU 崩溃 / 系统 Chrome 被沙箱拦 | 见 `04-environment.md` |

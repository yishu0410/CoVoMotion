# 03 · HyperFrames 字幕、数据卡片与可视化动画层

> 在中间版成片上叠加**同步字幕 + 数据面板 + 可视化动画**，产出最终成片，并保留可编辑 HTML 工程。
> 先读 `/hyperframes`（入口技能）确认路由；本流程属于「已有 footage 加字幕与信息层」。

## 1. 建项目

```bash
cd "$PROJECT_DIR"
HYPERFRAMES_SKIP_SKILLS=1 npx --no-install hyperframes init "$HF_DIR" \
  --resolution portrait \
  --video "$OUT_DIR/口播开场_精剪版.mp4" \
  --skip-transcribe --non-interactive
cd "$HF_DIR"
```

`--skip-transcribe` 是因为本流程的字幕文案来自阶段 1 转写稿，由人工/脚本对齐，不用模板自动转写。

## 2. 媒体契约（**必须遵守**）

> HyperFrames 要求：**视频元素静音 + 音频独立 `<audio>` 元素**。带音轨的 mp4 不能直接当 video 用。

```bash
ffmpeg -y -loglevel error -i "口播开场_精剪版.mp4" -c:v copy -an a-roll-silent.mp4
ffmpeg -y -loglevel error -i "口播开场_精剪版.mp4" -vn -c:a aac -b:a 192k voice.m4a
```

```html
<video id="a-roll" class="clip" src="a-roll-silent.mp4" muted playsinline
  data-start="0" data-duration="{{DURATION}}" data-track-index="0"
  style="position:absolute;inset:0;width:100%;height:100%;object-fit:cover"></video>
<audio id="voice" class="clip" src="voice.m4a"
  data-start="0" data-duration="{{DURATION}}" data-track-index="1" data-volume="1"></audio>
```

## 3. Composition 契约

复制 `assets/composition-template.html` → `index.html`，替换占位符。核心规则：

| 规则 | 说明 |
| --- | --- |
| 根节点 | `data-composition-id="main"`、`data-start/duration/width/height` |
| 每个可见层 | `class="clip"` + `data-start` / `data-duration` / `data-track-index`；轨道号唯一 |
| 动画 | `var tl = gsap.timeline({ paused:true })`，最后 `window.__timelines["main"] = tl` |
| 可 seek | 全部用 `tl.fromTo/set/from(..., absoluteTime)`，**不用** `setTimeout`、不用实时 `Date.now()` |
| 硬收尾 | 每组字幕/面板在结束时刻 `tl.set(el,{opacity:0,visibility:"hidden"}, end)`，防止跨段残留 |
| 自校验 | 注册前对每组 `tl.seek(end+.01)` 检查 computed style，最后 `tl.seek(0)` |
| 初始态 | CSS 里字幕/面板 `opacity:0; visibility:hidden` |

**时间轴来源**：`CAPS` / `PANELS` 的 `s/e` 来自阶段 1 逐字稿与 `scripts/detect-voice-segments.js` 的语音段；`data-duration` 与 GSAP 数组必须一致。

```js
var CAPS = [ {s:5.0,e:6.5}, {s:6.5,e:9.3}, ... ];   // {{CAP_GROUPS}}
var PANELS = [
  {id:"#panel-a", s:6.5, e:9.3, kids:".mini-card"},
  ...
];                                                  // {{PANEL_GROUPS}}
```

## 4. 视觉与布局规则（本项目定稿）

| 项 | 值 |
| --- | --- |
| 底色 | `#060a10`（深蓝黑） |
| 强调色 | `#d4af37` 金 / `#e8bf5a` 亮金 |
| 字幕 | `bottom:96px`，60px 粗体，深底圆角卡；关键词 `.hl` 金色、数字 `.num` 等宽 |
| 数据面板 | `left/right:64px; top:830px; min-height:340px`，半透明卡片 + 金边 |
| CTA | 收尾卡片，`top:470px`，21.4s 进入 |
| 动画 | 面板从右滑入、子元素 `back.out` 级联、顶栏分割线展开、装饰大字缓慢漂移 |

> ⚠️ **面板位置是本项目踩坑最多的地方**：竖屏人物面部约在 y=200–500，面板必须从**下巴以下**开始。本项目经三轮快照从 `top:296` → `720` → `790` → `830` 才定稿。**每次换原片都要重新快照确认**。

小卡片排版：`grid-template-columns: repeat(2,1fr)` + `white-space:nowrap` + `font-size:22px`，避免「口播精/剪」这类挤行。

## 5. CSS / 校验坑位

```css
/* 中文字体必须显式声明，否则 lint 报错 */
@font-face { font-family:"PingFang SC"; src: local("PingFang SC"); }
@font-face { font-family:"Heiti SC";    src: local("Heiti SC"); }
@font-face { font-family:"STHeiti";     src: local("STHeiti"); }
```

- 顶栏文字对比度不足 → 提亮：`#rail-label:#f1f5f9`、`#rail-mark:#ffe6a8`。
- 大字装饰 `#ghost` 会被当正文查对比度 → 加 `data-layout-ignore`。
- 所有 `data-*` 时间与 `DURATION` 一致；`gsap` 从 CDN 引入（`gsap@3.14.2`）。

## 6. 校验 → 快照 → 渲染

```bash
cd "$HF_DIR"
export HYPERFRAMES_BROWSER_PATH="$PROJECT_DIR/.motion-tools/hf-chrome-wrapper.sh"
export HYPERFRAMES_SKIP_SKILLS=1

npx --no-install hyperframes lint
npx --no-install hyperframes validate
npx --no-install hyperframes snapshot --at 7.5,10.5,16,20.5,21.8 --no-end --json
```

**快照必须逐帧看**：字幕是否清晰、卡片文字是否完整、人物面部是否露出、字幕与面板是否分离。不通过就改 `top` / 字号 / 列数，重拍快照，再渲染。

```bash
HYPERFRAMES_EXTRACT_CACHE_DIR=/tmp/hf-extract-cache \
npx --no-install hyperframes render --no-browser-gpu \
  --output "$OUT_DIR/口播可视化_字幕数据卡片版.mp4" \
  > /tmp/hf_render.log 2>&1
```

> 672 帧约 1 分钟，**后台执行 + 日志重定向**。退出时若报「沙箱拦截配置写入」，先 `ls -lh` 检查产物——**产物通常已正常落盘**，不必重渲。

## 7. 数据内容规则

| 面板类型 | 本项目用法 | 复用时 |
| --- | --- | --- |
| 形态图 | `1 → 8` 一稿八剪 | 数字必须来自原片/用户材料 |
| 流程列表 | 工作台四步（归集/精剪/包装/分发） | 按真实工作流改写 |
| 风格卡片 | 八种视频形态示例 | 只列真实能产出的形态 |
| 指标条 | `1 / 8 / 1` 总结 | 不得编造指标 |
| CTA | 评论区留言 · 获取工作流 | 按用户真实诉求改 |

> **面板里的数字、名称、指标一律不得凭空生成**，这是硬规则（见 `SKILL.md` §2）。

## 8. 坑位速查

| 现象 | 解法 |
| --- | --- |
| lint 中文字体报错 | 加 `@font-face src: local(...)` |
| validate 对比度警告 | 提亮顶栏；装饰字加 `data-layout-ignore` |
| 面板遮眼/压鼻 | `top` 迭代到 830，快照逐帧确认 |
| 卡片文字换行挤压 | 2 列布局 + `nowrap` + 缩字号 |
| 浏览器 GPU 崩溃 | `hf-chrome-wrapper.sh` + `--no-browser-gpu`（见 `04`） |
| 字幕跨段残留 | `tl.set(el,{opacity:0,visibility:"hidden"}, end)` |
| 退出报沙箱拦截 | 检查产物是否已生成，通常无需重渲 |
| 磁盘不足 | 先清 `/tmp` 帧与 extract cache（见 `04`） |

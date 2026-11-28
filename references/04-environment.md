# 04 · 本机环境与已知坑位

> 开工前读一遍。**路径以当前机器为准**；换机器时用下面「自检命令」重新核对，不要照抄。

## 1. 可执行与依赖路径

| 用途 | 路径 / 命令 |
| --- | --- |
| Node 22 | `/Users/yiyi/.workbuddy/binaries/node/versions/22.12.0/bin/node` |
| Node 模块（puppeteer-core） | `NODE_PATH=/Users/yiyi/.workbuddy/binaries/node/workspace/node_modules` |
| ffmpeg / ffprobe | `which ffmpeg ffprobe` |
| 系统 Chrome | `/Applications/Google Chrome.app/Contents/MacOS/Google Chrome` |
| 随包 headless shell | `/Users/yiyi/Library/Caches/ms-playwright/chromium_headless_shell-1208/chrome-headless-shell-mac-arm64/chrome-headless-shell` |
| HyperFrames CLI | `npx --no-install hyperframes`（本项目 `0.8.149`） |
| 中文字体 | `/System/Library/Fonts/STHeiti Medium.ttc` → `cp` 到 `/tmp/heiti.ttc`；`PingFang.ttc` |
| 音频转写 | `AudioTranscribe` 工具，或本地 `video-transcribe-local` 技能（faster-whisper） |
| 浏览器调试端口 | 9222 常被非 CDP 进程占用，用前先探 `curl /json/version`，占用改 9223 |

自检：

```bash
node --version; which ffmpeg ffprobe
ls -l "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
find ~/Library/Caches/ms-playwright -maxdepth 4 -name "chrome-headless-shell" -o -name "headless_shell" | head
ls /System/Library/Fonts/PingFang.ttc "/System/Library/Fonts/STHeiti Medium.ttc"
df -h / | tail -1
```

## 2. 浏览器包装脚本（**关键**）

沙箱与 Chromium GPU 进程冲突，直接调用 headless shell 会崩；系统 Chrome 会因改写 `CodeResources`/`RLZ` 被沙箱拦截。
**解法：包装脚本给随包 headless shell 追加 `--no-sandbox`，不改原程序。**

`$TOOLS_DIR/chrome-wrapper.sh`（Motion 渲染用）：

```sh
#!/bin/sh
exec "<HEADLESS_SHELL>" --no-sandbox "$@"
```

`$TOOLS_DIR/hf-chrome-wrapper.sh`（HyperFrames 用，额外禁共享内存）：

```sh
#!/bin/sh
exec "<HEADLESS_SHELL>" --no-sandbox --disable-dev-shm-usage "$@"
```

```bash
chmod +x "$TOOLS_DIR/chrome-wrapper.sh" "$TOOLS_DIR/hf-chrome-wrapper.sh"
# Motion
CHROME_PATH="$TOOLS_DIR/chrome-wrapper.sh" node assistant/motion.mjs run ... preview/render
# HyperFrames
HYPERFRAMES_BROWSER_PATH="$TOOLS_DIR/hf-chrome-wrapper.sh" npx --no-install hyperframes render --no-browser-gpu ...
```

`--no-browser-gpu` 强制软件渲染，配合包装脚本最稳。

## 3. 沙箱与权限

- 渲染类命令需要 `dangerouslyDisableSandbox: true`，否则浏览器启动被拦。
- **退出阶段常报「拦截配置文件写入」**：这是退出时写 `~/.hyperframes/config.json` 被拦，**产物通常已正常落盘**。先 `ls -lh "$OUT"` 与 `tail /tmp/hf_render.log` 确认，不要盲目重渲。
- 往 `~/Desktop` 写文件同样需要沙箱放行；交付物优先放项目工作区。
- 自写 CDP 脚本连 Chrome 必须 `websocket.create_connection(ws_url, suppress_origin=True)`，否则 403 拒握手。

## 4. 磁盘与临时文件

渲染 150 帧 PNG + HyperFrames extract cache 会吃掉数 GB。开工前：

```bash
df -h / | tail -1
rm -rf /tmp/intro_frames /tmp/hf-extract-cache /tmp/*.png
rm -f ~/.hyperframes/config.json.lock          # 陈旧锁会让 doctor/validate 误报
```

渲染完及时清理帧目录与缓存，保留成片与工程。

## 5. 网络与代理

| 场景 | 做法 |
| --- | --- |
| 官网元数据 / API | `curl --noproxy '*' --ipv4`，绕开死代理 `127.0.0.1:61617` |
| git clone | `git -c http.proxy= -c https.proxy= clone ...` |
| 被墙站点（x.com 等） | 用**系统代理** `scutil --proxy`（本机 HTTP/HTTPS `127.0.0.1:11304`、SOCKS `11305`），`curl -x http://127.0.0.1:11304`，并放行沙箱 |
| GitHub API/上传 | 必须 IPv4（`curl --ipv4 --noproxy '*'`）；IPv6 必挂 |

## 6. 长任务执行约定

- **单条 Bash 命令约 2 分钟上限**，超时 SIGTERM(137) 且输出全丢。
- 渲染、批量上传一律 `run_in_background: true` + `> /tmp/xxx.log 2>&1; echo "exit=$?" >> /tmp/xxx.log`。
- 爬虫类循环一次只跑 1 个单元，分批调用，不要一个 `for` 跑完。

## 7. 编辑与验证铁律

- **同一文件不要并行发起多次编辑**：可能出现「工具返回成功但改动未落盘」的静默丢失。写入后用 `grep`/`Read` 逐项核对；发现丢失改串行补写。
- **JS 注入静态 HTML 后必须实测真实渲染**：用 Chrome headless + puppeteer-core 跑一遍，检查 `pageerror` / `console.error`，不能只做静态语法检查。
- **CSS 类名撞名**：单类名选择器会命中把该词当修饰类的元素（如 `.ai` 命中 `.msg.ai`）。组件主类用组合名，修饰类避免与主类重词。
- 模板/素材**验签通过**才运行；不修改受保护包、不手工覆盖。

## 8. 项目空间约定

- 每个项目根目录保留 `agents.md` 与 `memory.md`（用户自定义要求）。
- 日志写入 `.workbuddy/memory/YYYY-MM-DD.md`（追加，不覆盖），长期结论沉淀到项目 `memory.md`。
- 成片统一放 `$OUT_DIR/成片/`，制作记录放 `成片/制作记录/`。

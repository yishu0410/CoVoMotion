#!/bin/sh
# HyperFrames 渲染浏览器包装：额外禁共享内存，配合 --no-browser-gpu 使用
# 复制后把 {{HEADLESS_SHELL}} 替换为随包 headless shell 绝对路径，然后 chmod +x
# 使用：HYPERFRAMES_BROWSER_PATH=<this script> npx hyperframes render --no-browser-gpu
exec "{{HEADLESS_SHELL}}" --no-sandbox --disable-dev-shm-usage "$@"

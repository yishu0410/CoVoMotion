#!/bin/sh
# Motion 渲染浏览器包装：绕开沙箱与 GPU 进程冲突
# 复制后把 {{HEADLESS_SHELL}} 替换为随包 headless shell 绝对路径，然后 chmod +x
# 使用：CHROME_PATH=<this script> node assistant/motion.mjs run ... preview/render
exec "{{HEADLESS_SHELL}}" --no-sandbox "$@"

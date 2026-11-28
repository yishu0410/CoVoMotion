#!/bin/bash
# 一键搭建本流程的项目骨架：目录 + 从 assets 复制模板 + 列出待替换占位符。
# 用法： bash scaffold.sh <PROJECT_DIR>
# 之后按 SKILL.md §1.2 填变量、替换占位符，再走七阶段流水线。
set -euo pipefail

PROJECT_DIR="${1:?usage: scaffold.sh <PROJECT_DIR>}"
SKILL_DIR="$(cd "$(dirname "$0")/.." && pwd)"
A="$SKILL_DIR/assets"

mkdir -p "$PROJECT_DIR/.motion-tools/assistant" \
         "$PROJECT_DIR/成片/制作记录" \
         "$PROJECT_DIR/hyperframes-口播可视化"

cp "$A/intro-3d.html"              "$PROJECT_DIR/.motion-tools/intro-3d.html"
cp "$A/render_intro.js"            "$PROJECT_DIR/.motion-tools/render_intro.js"
cp "$A/composition-template.html"  "$PROJECT_DIR/hyperframes-口播可视化/index.html"
cp "$A/chrome-wrapper.sh"          "$PROJECT_DIR/.motion-tools/chrome-wrapper.sh"
cp "$A/hf-chrome-wrapper.sh"       "$PROJECT_DIR/.motion-tools/hf-chrome-wrapper.sh"
cp "$A/inputs.example.json"        "$PROJECT_DIR/成片/制作记录/inputs.example.json"
cp "$A/music-request.example.json" "$PROJECT_DIR/成片/制作记录/music-request.example.json"
chmod +x "$PROJECT_DIR/.motion-tools/chrome-wrapper.sh" \
         "$PROJECT_DIR/.motion-tools/hf-chrome-wrapper.sh"

echo "=== 骨架已建 ==="
find "$PROJECT_DIR" -maxdepth 2 -type d | sort
echo
echo "=== 待替换占位符（替换完 grep '{{' 应无输出）==="
grep -ohE '\{\{[A-Z_]+\}\}' "$PROJECT_DIR/.motion-tools/intro-3d.html" \
  "$PROJECT_DIR/.motion-tools/render_intro.js" \
  "$PROJECT_DIR/hyperframes-口播可视化/index.html" \
  "$PROJECT_DIR/.motion-tools/chrome-wrapper.sh" \
  "$PROJECT_DIR/.motion-tools/hf-chrome-wrapper.sh" \
  "$PROJECT_DIR/成片/制作记录/"*.example.json 2>/dev/null | sort -u
echo
echo "=== 下一步 ==="
echo "1) 填 TITLE/SUBTITLE/TAGLINE、SRC、MOTION、时长变量"
echo "2) 替换所有 {{...}}，并把人物静帧放到 成片/人物静帧.png"
echo "3) 读 references/04-environment.md 核对浏览器与字体路径"
echo "4) 按 SKILL.md §4 七阶段执行"

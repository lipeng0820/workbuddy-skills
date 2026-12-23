#!/bin/bash
# Sync one skill from ~/.workbuddy/skills/<name> into this repo and refresh README index.
set -euo pipefail

NAME="${1:-}"
if [ -z "$NAME" ]; then
  echo "Usage: $0 <skill-name>" >&2
  exit 1
fi

REPO="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$HOME/.workbuddy/skills/$NAME"
DST="$REPO/skills/$NAME"

if [ ! -f "$SRC/SKILL.md" ]; then
  echo "Skill not found: $SRC/SKILL.md" >&2
  exit 2
fi

rm -rf "$DST"
cp -R "$SRC" "$DST"
echo "Synced: $SRC -> $DST"

python3 - "$REPO/README.md" "$REPO/skills" <<'PY'
import glob, os, re, sys

readme, skills_dir = sys.argv[1], sys.argv[2]
text = open(readme, encoding="utf-8").read()
rows = []
for skill_md in sorted(glob.glob(os.path.join(skills_dir, "*", "SKILL.md"))):
    name = os.path.basename(os.path.dirname(skill_md))
    head = open(skill_md, encoding="utf-8").read().split("---", 2)
    desc = ""
    if len(head) > 2:
        m = re.search(r"^description:\s*(.+)$", head[1], re.M)
        if m:
            desc = m.group(1).strip().strip('"').strip("'")
    platform = "macOS" if "macOS" in (head[1] if len(head) > 2 else "") else "通用"
    rows.append(f"| [{name}](skills/{name}/SKILL.md) | {desc} | {platform} | `cp -R skills/{name} ~/.workbuddy/skills/` |")

table = "| Skill | 说明 | 平台 | 安装 |\n|---|---|---|---|\n" + "\n".join(rows) + "\n"
pattern = re.compile(r"\| Skill \| 说明 \|.*?(?=<!-- INDEX_END)", re.S)
new_text = pattern.sub(table + "\n", text, count=1)
open(readme, "w", encoding="utf-8").write(new_text)
print("README index refreshed:", len(rows), "skill(s)")
PY

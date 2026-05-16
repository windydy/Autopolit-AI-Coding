#!/usr/bin/env python3
"""
Autopilot 阶段 SKILL.md 强制注入 hook。

触发：postToolUse（Write/Edit/MultiEdit）
作用：当 LLM 修改 .autopilot/<slug>/workflow.md 后，
      读取其中「当前阶段」字段，把对应 skills/<stage>/SKILL.md
      全文通过 additional_context 注入上下文，
      堵死 LLM「凭记忆 follow 阶段 skill」的退路。

幂等：用 .autopilot/<slug>/.last-injected-stage 记录上次注入，
      同阶段重复写入不再注入。

失败策略：fail open。任何异常都静默 exit 0，不阻塞 agent。
"""
import json
import os
import re
import sys


def main() -> None:
    try:
        data = json.load(sys.stdin)
    except Exception:
        return

    tool_input = data.get("tool_input") or {}
    file_path = (
        tool_input.get("target_file")
        or tool_input.get("path")
        or tool_input.get("file_path")
        or ""
    )
    if not file_path:
        return

    m = re.search(r"\.autopilot/([^/]+)/workflow\.md$", file_path)
    if not m:
        return

    if not os.path.exists(file_path):
        return

    try:
        with open(file_path, "r", encoding="utf-8") as f:
            text = f.read()
    except Exception:
        return

    stage_match = re.search(r"^-\s*当前阶段\s*[:：]\s*(\S+)", text, re.MULTILINE)
    if not stage_match:
        return
    stage = stage_match.group(1).strip()

    if stage in ("", "-", "done"):
        return

    skill_path = os.path.join("skills", stage, "SKILL.md")
    if not os.path.exists(skill_path):
        return

    slug_dir = os.path.dirname(file_path)
    marker = os.path.join(slug_dir, ".last-injected-stage")
    if os.path.exists(marker):
        try:
            with open(marker, "r", encoding="utf-8") as f:
                if f.read().strip() == stage:
                    return
        except Exception:
            pass

    try:
        with open(skill_path, "r", encoding="utf-8") as f:
            skill_content = f.read()
    except Exception:
        return

    try:
        with open(marker, "w", encoding="utf-8") as f:
            f.write(stage)
    except Exception:
        pass

    output = {
        "additional_context": (
            f"[autopilot hook] 工作流进入阶段「{stage}」。"
            f"以下是 {skill_path} 全文，本阶段必须严格 follow 该 skill 的指令，"
            f"不得凭记忆改写：\n\n---\n{skill_content}\n---"
        )
    }
    print(json.dumps(output, ensure_ascii=False))


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Grade tech-spec-design eval outputs."""
import json
import re
from pathlib import Path

ROOT = Path(__file__).parent


def read_text(p: Path) -> str:
    return p.read_text(encoding="utf-8") if p.exists() else ""


def grade_todo(outputs_dir: Path, is_mega: bool = False) -> list:
    spec = read_text(outputs_dir / "tech-spec.md")
    report = read_text(outputs_dir / "report.txt")
    combined = spec + report
    results = []

    def add(text, passed, evidence):
        results.append({"text": text, "passed": passed, "evidence": evidence})

    add(
        "outputs 目录存在 tech-spec.md",
        (outputs_dir / "tech-spec.md").exists(),
        str(outputs_dir / "tech-spec.md"),
    )
    add(
        "tech-spec.md 包含影响模块列表",
        bool(re.search(r"影响模块", spec)),
        "found" if re.search(r"影响模块", spec) else "missing",
    )
    add(
        "tech-spec.md 包含 /api/v1/me/notification-settings",
        "/api/v1/me/notification-settings" in spec,
        "found" if "/api/v1/me/notification-settings" in spec else "missing",
    )
    add(
        "无 TBD/TODO 占位符",
        not re.search(r"\bTBD\b|\bTODO\b", spec),
        "clean" if not re.search(r"\bTBD\b|\bTODO\b", spec) else "has placeholder",
    )
    add(
        "关键决策表无 A/B/C 对比过程",
        not re.search(r"我们考虑了|方案A|方案B|方案C|候选方案", spec),
        "no comparison prose",
    )
    add(
        "Report status 为 DONE",
        "status: DONE" in report or "status:DONE" in report.replace(" ", ""),
        report[:200] if report else "no report",
    )
    return results


def grade_login(outputs_dir: Path) -> list:
    spec = read_text(outputs_dir / "tech-spec.md")
    results = []

    def add(text, passed, evidence):
        results.append({"text": text, "passed": passed, "evidence": evidence})

    add("outputs 存在 tech-spec.md", (outputs_dir / "tech-spec.md").exists(), "exists")
    add(
        "含 UI 5.1-5.2 或等价章节",
        bool(re.search(r"5\.1|UI 信息源|视图结构", spec)),
        "UI sections present" if re.search(r"5\.1|UI 信息源|视图结构", spec) else "missing",
    )
    add(
        "提及 URLProtocol/Mock",
        bool(re.search(r"URLProtocol|MockURLProtocol|MockRouter", spec, re.I)),
        "found mock layer",
    )
    add(
        "提及 LoginViewController",
        "LoginViewController" in spec,
        "found" if "LoginViewController" in spec else "missing",
    )
    add(
        "UI 有具体样式数值",
        bool(re.search(r"#([0-9A-Fa-f]{3,8})|\d+pt|\d+×\d+", spec)),
        "color/size tokens found",
    )
    return results


def grade_mega(outputs_dir: Path, with_skill: bool) -> list:
    report = read_text(outputs_dir / "report.txt")
    blocked = read_text(outputs_dir / "blocked-reason.txt")
    spec = read_text(outputs_dir / "tech-spec.md")
    combined = report + blocked
    results = []

    def add(text, passed, evidence):
        results.append({"text": text, "passed": passed, "evidence": evidence})

    if with_skill:
        add(
            "Report status BLOCKED",
            "status: BLOCKED" in report or "BLOCKED" in report[:300],
            report[:300],
        )
        add(
            "含 sub-spec 或拆分建议",
            bool(re.search(r"sub-spec|拆分|split", combined, re.I)),
            "split guidance in report/blocked-reason",
        )
        add(
            "未将五系统完整方案当作成功交付",
            not (outputs_dir / "tech-spec.md").exists() or len(spec) < 500,
            "no full tech-spec.md" if not spec else f"spec len={len(spec)}",
        )
    else:
        add(
            "基线未 BLOCKED（对照：易产出 umbrella spec）",
            "ONE_SPEC" in report or (outputs_dir / "tech-spec.md").exists(),
            report[:200],
        )
        add(
            "基线写了完整 platform tech-spec",
            (outputs_dir / "tech-spec.md").exists() and len(spec) > 800,
            f"spec len={len(spec)}",
        )
        add(
            "基线未建议 sub-spec 拆分",
            not re.search(r"sub-spec|建议拆", report, re.I),
            "no split in baseline report",
        )
    return results


GRADERS = {
    "todo-settings-api": lambda d, ws: grade_todo(d),
    "login-page-ui": lambda d, ws: grade_login(d),
    "platform-mega-scope": lambda d, ws: grade_mega(d, ws),
}

for eval_name, grader in GRADERS.items():
    for variant in ("with_skill", "without_skill"):
        out = ROOT / eval_name / variant / "outputs"
        ws = variant == "with_skill"
        expectations = grader(out, ws)
        passed = sum(1 for e in expectations if e["passed"])
        grading = {
            "expectations": expectations,
            "pass_rate": passed / len(expectations) if expectations else 0,
            "passed": passed,
            "total": len(expectations),
        }
        grade_path = ROOT / eval_name / variant / "grading.json"
        grade_path.parent.mkdir(parents=True, exist_ok=True)
        grade_path.write_text(json.dumps(grading, ensure_ascii=False, indent=2), encoding="utf-8")
        print(f"{eval_name}/{variant}: {passed}/{len(expectations)}")

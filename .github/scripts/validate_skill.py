#!/usr/bin/env python3
"""Lightweight CI validator for nlmixr2-skill.

Checks:
1. SKILL.md YAML frontmatter (required fields, valid slug, <= 500 lines).
2. Internal relative path integrity across SKILL.md, references/*.md,
   assets/report-template.qmd, and README.md.
3. Repository hygiene (no accidentally committed caches or HTML outputs).
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MAX_SKILL_LINES = 500
REQUIRED_FRONTMATTER_KEYS = ("name", "description", "license")


def fail(errors: list[str], msg: str) -> None:
    errors.append(msg)


def parse_frontmatter(text: str) -> tuple[dict[str, str], str | None]:
    lines = text.splitlines()
    if not lines or lines[0].strip() != "---":
        return {}, "SKILL.md must start with YAML frontmatter delimiter '---'."

    end_idx = None
    for i in range(1, len(lines)):
        if lines[i].strip() == "---":
            end_idx = i
            break
    if end_idx is None:
        return {}, "SKILL.md YAML frontmatter is missing closing '---'."

    fm: dict[str, str] = {}
    current_key: str | None = None
    for raw in lines[1:end_idx]:
        if not raw.strip() or raw.lstrip().startswith("#"):
            continue
        if not raw[0].isspace() and ":" in raw:
            key, val = raw.split(":", 1)
            current_key = key.strip()
            fm[current_key] = val.strip()
        elif current_key is not None:
            fm[current_key] = (fm[current_key] + " " + raw.strip()).strip()
    return fm, None


def validate_skill_md(errors: list[str]) -> str:
    skill_path = ROOT / "SKILL.md"
    if not skill_path.is_file():
        fail(errors, "Missing SKILL.md at repository root.")
        return ""

    text = skill_path.read_text(encoding="utf-8")
    line_count = len(text.splitlines())
    if line_count > MAX_SKILL_LINES:
        fail(
            errors,
            f"SKILL.md has {line_count} lines (exceeds {MAX_SKILL_LINES}-line guardrail).",
        )

    fm, err = parse_frontmatter(text)
    if err:
        fail(errors, err)
        return text

    for key in REQUIRED_FRONTMATTER_KEYS:
        val = fm.get(key, "").lstrip(">-|").strip()
        if not val:
            fail(errors, f"SKILL.md frontmatter missing required non-empty key: '{key}'.")

    name = fm.get("name", "").strip().strip("\"'")
    if name and not re.fullmatch(r"[a-z0-9-]+", name):
        fail(
            errors,
            f"SKILL.md frontmatter 'name' must match ^[a-z0-9-]+$, got '{name}'.",
        )

    print(f"[OK] SKILL.md frontmatter valid (name={name}, {line_count} lines)")
    return text


def check_backtick_paths(source_file: Path, text: str, errors: list[str]) -> int:
    pattern = re.compile(
        r"`((?:assets|scripts|references|docs)/[A-Za-z0-9._/-]+\.[A-Za-z0-9]+|SKILL\.md|LICENSE)`"
    )
    checked = 0
    for match in pattern.finditer(text):
        rel = match.group(1)
        if "*" in rel:
            continue
        target = ROOT / rel
        checked += 1
        if not target.is_file():
            fail(
                errors,
                f"Broken path reference '{rel}' in {source_file.relative_to(ROOT)}.",
            )
    return checked


def validate_paths(skill_text: str, errors: list[str]) -> None:
    total = 0
    total += check_backtick_paths(ROOT / "SKILL.md", skill_text, errors)

    ref_dir = ROOT / "references"
    if ref_dir.is_dir():
        for ref_file in sorted(ref_dir.glob("*.md")):
            total += check_backtick_paths(
                ref_file, ref_file.read_text(encoding="utf-8"), errors
            )

    # Validate assets/report-template.qmd source() and data_file paths
    template = ROOT / "assets" / "report-template.qmd"
    if template.is_file():
        qmd_text = template.read_text(encoding="utf-8")
        for m in re.finditer(r'source\("([^"]+)"\)', qmd_text):
            rel = m.group(1)
            resolved = (template.parent / rel).resolve()
            total += 1
            if not resolved.is_file():
                fail(errors, f"Broken source() path '{rel}' in assets/report-template.qmd.")
        for m in re.finditer(r'data_file\s*<-\s*"([^"]+)"', qmd_text):
            rel = m.group(1)
            resolved = (template.parent / rel).resolve()
            total += 1
            if not resolved.is_file():
                fail(
                    errors,
                    f"Broken data_file path '{rel}' in assets/report-template.qmd.",
                )
    else:
        fail(errors, "Missing assets/report-template.qmd.")

    # Validate README.md local links and images
    readme = ROOT / "README.md"
    if readme.is_file():
        rd_text = readme.read_text(encoding="utf-8")
        total += check_backtick_paths(readme, rd_text, errors)
        for m in re.finditer(r'(?:!\[[^\]]*\]\(|src="|href=")([^")]+)[")]', rd_text):
            target_str = m.group(1).strip()
            if target_str.startswith(("http://", "https://", "#", "mailto:")):
                continue
            target = ROOT / target_str
            total += 1
            if not target.exists():
                fail(errors, f"Broken local asset/link '{target_str}' in README.md.")

    print(f"[OK] Checked {total} internal path references across docs, references, and template")


def validate_hygiene(errors: list[str]) -> None:
    forbidden_suffixes = {".zip", ".rds", ".html"}
    for path in ROOT.rglob("*"):
        if ".git" in path.parts:
            continue
        if path.is_dir() and path.name == "cache":
            fail(errors, f"Forbidden cache directory found: {path.relative_to(ROOT)}")
        elif path.is_file() and path.suffix.lower() in forbidden_suffixes:
            fail(errors, f"Forbidden build/fit artifact found: {path.relative_to(ROOT)}")

    print("[OK] Repository hygiene clean (no cache/, .zip, .rds, or .html artifacts)")


def main() -> int:
    errors: list[str] = []
    skill_text = validate_skill_md(errors)
    validate_paths(skill_text, errors)
    validate_hygiene(errors)

    if errors:
        print("\nValidation FAILED:", file=sys.stderr)
        for e in errors:
            print(f"  - {e}", file=sys.stderr)
        return 1

    print("\nAll skill checks passed.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

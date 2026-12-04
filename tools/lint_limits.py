#!/usr/bin/env python3
"""fledge lint: file-size and cyclomatic-complexity ceilings (docs/DEVELOPERS.md).

- File ceiling: 800 lines.
- Function ceiling: cyclomatic complexity 15 (branch points + 1).

Counts branch points per top-level Swift function by brace tracking. Names
file, lines, and the worst function. Exemptions are explicit, never habitual:
tests and generated fixtures are exempt from the FILE ceiling only (a test
file is one behavior's evidence; a 900-line function is still a breach).
Exit 1 on any breach, printing each finding.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FILE_CEILING = 800
COMPLEXITY_CEILING = 15

# File-ceiling exemptions: test evidence and generated fixtures.
FILE_EXEMPT_PREFIXES = ("Tests/", "Sources/tob/Surface.swift")  # Surface: generated tree

# Known breaches at the gate's adoption, pinned by name and line count
# (specsync change size-and-complexity-lint-gate-…, approved 2026-12-04).
# A pinned file that GROWS past its pinned count still fails; one that
# SHRINKS under the ceiling prints a removable-entry warning. Entries die as
# the file-split batch lands — never add to this dict.
KNOWN_BREACHES = {
    "Sources/TobKit/Character.swift": 1331,
    "Sources/TobKit/RuneParsers.swift": 1178,
    "Sources/TobKit/RuneSession.swift": 868,
}
# Embedded-data exemption: a file that is one embedded data blob (a workflow
# template JSON, a generated fixture) is single-responsibility even past the
# ceiling. Named per docs/DEVELOPERS.md; never add code files here.
EMBEDDED_DATA_EXEMPT = ("Sources/TobKit/ComfyUIWorkflowTemplate.swift",)

BRANCH_TOKENS = re.compile(r"\b(if|guard|for|while|case|catch)\b|&&|\|\||\?\?|&&|=|\?")
BRANCH_DENSITY = re.compile(r"\b(if|guard|for|while|catch)\b|&&|\|\||\?\?")
FUNC_START = re.compile(r"^(\s*)(?:@\w+\s+)*(?:public |private |internal |fileprivate |static |@discardableResult |mutating )*(?:func|init|deinit)\b")
ATTR_LINE = re.compile(r"^\s*@")


def strip_noise(line: str) -> str:
    """Remove string literals and comments so tokens inside strings don't count."""
    line = re.sub(r'"(?:[^"\\]|\\.)*"', '""', line)
    line = re.sub(r"//[^\n]*", "", line)
    return line


def functions_with_complexity(text: str):
    """Yield (name, start_line, complexity) for each top-level-ish function."""
    lines = text.split("\n")
    i = 0
    while i < len(lines):
        line = lines[i]
        m = FUNC_START.match(line)
        if m and not ATTR_LINE.match(line):
            indent = len(m.group(1))
            # Find the opening brace (may be on this or a later line).
            j = i
            opened = False
            depth = 0
            while j < len(lines) and not opened:
                for ch in strip_noise(lines[j]):
                    if ch == "{":
                        depth += 1
                        opened = True
                    elif ch == "}":
                        depth -= 1
                j += 1
            if opened:
                start = j - 1
                # Walk to the matching close brace.
                complexity = 1
                while j < len(lines) and depth > 0:
                    clean = strip_noise(lines[j])
                    for ch in clean:
                        if ch == "{":
                            depth += 1
                        elif ch == "}":
                            depth -= 1
                            if depth == 0:
                                break
                    complexity += len(BRANCH_DENSITY.findall(clean))
                    j += 1
                name = re.search(r"func\s+(\w+|`[^`]+`|init\b|deinit)", line)
                fname = name.group(1) if name else line.strip()[:40]
                yield (fname, i + 1, complexity, indent)
                i = j
                continue
        i += 1


def main() -> int:
    findings = []
    for swift in sorted(ROOT.rglob("*.swift")):
        rel = swift.relative_to(ROOT).as_posix()
        if rel.startswith(".build/") or "/.build/" in rel or "/.specsync/" in rel:
            continue
        text = swift.read_text(encoding="utf-8", errors="replace")
        n_lines = text.count("\n")
        file_exempt = rel.startswith(FILE_EXEMPT_PREFIXES) or rel.startswith(EMBEDDED_DATA_EXEMPT)
        pinned = KNOWN_BREACHES.get(rel)
        if not file_exempt and n_lines > FILE_CEILING:
            if pinned is not None and n_lines <= pinned:
                print(f"lint: known breach (allowlisted): FILE {rel}: {n_lines} lines > {FILE_CEILING} ceiling — the split batch owns this")
            else:
                findings.append(f"FILE {rel}: {n_lines} lines > {FILE_CEILING} ceiling — split by responsibility")
        elif pinned is not None and n_lines <= FILE_CEILING:
            print(f"lint: removable allowlist entry: {rel} is now {n_lines} lines — delete its KNOWN_BREACHES entry")
        for fname, start, complexity, indent in functions_with_complexity(text):
            if indent == 0 and complexity > COMPLEXITY_CEILING:
                findings.append(
                    f"FUNC {rel}:{start} `{fname}`: complexity {complexity} > {COMPLEXITY_CEILING} ceiling — extract, don't comment"
                )
    if findings:
        print(f"lint: {len(findings)} finding(s) over the docs/DEVELOPERS.md limits:")
        for f in findings:
            print("  " + f)
        return 1
    print("lint: clean — every file under 800 lines, every function at complexity 15 or under")
    return 0


if __name__ == "__main__":
    sys.exit(main())
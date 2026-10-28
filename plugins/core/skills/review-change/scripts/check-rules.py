#!/usr/bin/env python3
"""Deterministic code-rules check for review-change.

Runs mechanical checks against `git diff <base>` and exits non-zero on blockers.
"""
import argparse
import os
import re
import subprocess
import sys

DEBUG_PATTERNS = [
    re.compile(r"console\.log\b"),
    re.compile(r"\bdebugger\b"),
    re.compile(r"\bprint\("),
    re.compile(r"fmt\.Println\b"),
    re.compile(r"\bTODO\b"),
    re.compile(r"\bFIXME\b"),
]

SOURCE_EXTS = {".py", ".js", ".ts", ".tsx", ".jsx", ".go", ".rs", ".java", ".rb", ".c", ".cpp", ".cc", ".h"}
TEST_MARKERS = ("test", "spec", "_test", ".test.")


def run(cmd, cwd=None):
    return subprocess.run(cmd, cwd=cwd, capture_output=True, text=True)


def detect_base(repo):
    for b in ("main", "master"):
        r = run(["git", "rev-parse", "--verify", b], cwd=repo)
        if r.returncode == 0:
            return b
    r = run(["git", "rev-parse", "--abbrev-ref", "HEAD"], cwd=repo)
    return r.stdout.strip() or "HEAD"


def git_diff(repo, base):
    r = run(["git", "diff", base], cwd=repo)
    return r.stdout


def untracked_files(repo):
    r = run(["git", "ls-files", "--others", "--exclude-standard"], cwd=repo)
    return [f for f in r.stdout.splitlines() if f.strip()]


def parse_diff(diff_text):
    """Return list of (path, line_no, content) for added lines."""
    added = []
    path = None
    new_line = 0
    for line in diff_text.splitlines():
        if line.startswith("+++ b/"):
            path = line[6:]
            continue
        if line.startswith("@@"):
            m = re.search(r"\+(\d+)", line)
            if m:
                new_line = int(m.group(1)) - 1
            continue
        if line.startswith("+") and not line.startswith("+++"):
            new_line += 1
            added.append((path, new_line, line[1:]))
        elif line.startswith(" "):
            new_line += 1
        # removed lines don't advance new_line
    return added


def changed_files(diff_text):
    files = set()
    for line in diff_text.splitlines():
        if line.startswith("+++ b/"):
            files.add(line[6:])
    return files


def is_test(path):
    base = os.path.basename(path).lower()
    return any(m in base for m in TEST_MARKERS)


def is_source(path):
    return os.path.splitext(path)[1].lower() in SOURCE_EXTS and not is_test(path)


def is_manifest(path):
    name = os.path.basename(path).lower()
    return name in {"package.json", "requirements.txt", "pyproject.toml", "go.mod", "cargo.toml", "pom.xml"}


def check(repo, base):
    diff = git_diff(repo, base)
    added = parse_diff(diff)
    changed = changed_files(diff)
    findings = []

    # Rule 10: debug leftovers
    for path, ln, content in added:
        for pat in DEBUG_PATTERNS:
            if pat.search(content):
                findings.append(f"{path}:{ln}: [Blocker] debug leftover ({pat.pattern})")
                break

    # Rule 7: error swallowing
    for path, ln, content in added:
        s = content.strip()
        if re.search(r"except\s*:\s*pass", s) or re.search(r"catch\s*\([^)]*\)\s*\{\s*\}", s):
            findings.append(f"{path}:{ln}: [Blocker] error swallowing (empty catch/except: pass)")
        if re.search(r"catch\s*\([^)]*\)\s*\{\s*\}", s):
            pass

    # Rule 14: nesting depth > 2 (indentation >= 12 spaces)
    for path, ln, content in added:
        if content.strip() == "":
            continue
        indent = len(content) - len(content.lstrip(" \t"))
        spaces = indent * 4 if "\t" in content and " " not in content[:indent] else indent
        if spaces >= 12:
            findings.append(f"{path}:{ln}: [Blocker] nesting depth > 2")

    # Rule 13: new dependencies in manifests
    for path, ln, content in added:
        if is_manifest(path):
            # skip structural lines
            s = content.strip()
            if s and not s.startswith(("}", "]", "{", "[", '"name"', '"version"', '"description"', '"main"', '"scripts"', '"dependencies":', '"devDependencies":')):
                findings.append(f"{path}:{ln}: [Blocker] new dependency added")

    # Missing tests: source files changed but no test file changed
    source_changed = [f for f in changed if is_source(f)]
    test_changed = [f for f in changed if is_test(f)]
    if source_changed and not test_changed:
        for f in source_changed:
            findings.append(f"{f}:1: [Blocker] missing test file for modified source")

    # untracked files treated as added (best-effort)
    for uf in untracked_files(repo):
        full = os.path.join(repo, uf)
        if not os.path.isfile(full):
            continue
        try:
            with open(full) as fh:
                lines = fh.readlines()
        except Exception:
            continue
        for i, content in enumerate(lines, 1):
            for pat in DEBUG_PATTERNS:
                if pat.search(content):
                    findings.append(f"{uf}:{i}: [Blocker] debug leftover ({pat.pattern})")
                    break
        if is_source(uf) and uf not in test_changed and not any(is_test(x) for x in changed):
            # only flag if no tests changed at all
            if not test_changed:
                findings.append(f"{uf}:1: [Blocker] missing test file for modified source")

    return findings


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("base", nargs="?")
    parser.add_argument("--base", dest="base_opt")
    parser.add_argument("--repo", default=".")
    args = parser.parse_args()
    base = args.base_opt or args.base
    repo = os.path.abspath(args.repo)
    if not base:
        base = detect_base(repo)
    findings = check(repo, base)
    if findings:
        for f in findings:
            print(f)
        sys.exit(1)
    print("No mechanical blockers found.")
    sys.exit(0)


if __name__ == "__main__":
    main()

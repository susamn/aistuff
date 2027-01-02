#!/usr/bin/env python3
"""Audit active skills against the canonical skill-anatomy-and-lifecycle contract.

Runs 6 mechanical checks (layout, frontmatter, resources, scripts, isolation, timeline).
Retired skills in deprecated/ are skipped except for checking redundant .disabled suffixes.

stdout: one finding per line (SEV  skill  check  message)
stderr: summary counts and diagnostics
exit: 0 clean · 1 errors found · 2 cannot run
"""
import os
import re
import subprocess
import sys

SCRIPT_DIR = os.path.dirname(os.path.realpath(__file__))
DEFAULT_SKILLS_DIR = os.path.abspath(os.path.join(SCRIPT_DIR, "..", "..", ".."))
SKILLS_DIR = os.path.abspath(
    os.path.expanduser(os.environ.get("SKILLS_DIR", DEFAULT_SKILLS_DIR))
)

ACTIVE_BUCKETS = ["engineering", "productivity", "meta", "misc", "personal", "in-progress"]
ALL_BUCKETS = ACTIVE_BUCKETS + ["deprecated"]

REQUIRED_FIELDS = [
    "name",
    "description",
    "version",
    "kind",
    "intent",
    "triggers",
    "created_at",
    "updated_at",
]
VALID_KINDS = {"data", "guidance", "system", "media", "meta", "debug"}

# Agent-specific tool names must not appear in `tools:` because skills deploy to multiple agents.
AGENT_PRIMITIVES = {
    "write_to_file", "view_file", "read_file", "edit_file",
    "run_command", "list_directory", "search_files",
    "activate_skill", "web_search",
}

SEMVER = re.compile(r"^\d+\.\d+\.\d+$")
ISODATE = re.compile(r"^\d{4}-\d{2}-\d{2}$")
BUDGET = 200

findings = []  # list of (severity, skill, check, message)


def add(sev, skill, check, msg):
    findings.append((sev, skill, check, msg))


def parse_frontmatter(text):
    """Parse minimal YAML frontmatter (scalars and '- ' lists) without PyYAML."""
    lines = text.splitlines()
    if not lines or lines[0].strip() != "---":
        return None
    try:
        end = next(i for i in range(1, len(lines)) if lines[i].strip() == "---")
    except StopIteration:
        return None

    for i in range(1, end):
        if lines[i].strip() == "...":
            return ("DOCEND", i + 1)

    data, key = {}, None
    for raw in lines[1:end]:
        if not raw.strip() or raw.lstrip().startswith("#"):
            continue
        if re.match(r"^\s+-\s+", raw):
            if key:
                data.setdefault(key, []).append(re.sub(r"^\s+-\s+", "", raw).strip())
            continue
        m = re.match(r"^([A-Za-z_][A-Za-z0-9_]*):\s*(.*)$", raw)
        if m:
            key, val = m.group(1), m.group(2).strip()
            data[key] = val if val else []
    return data


def strip_comment(s):
    return re.sub(r"\s+#.*$", "", s).strip()


def prose_only(text):
    """Strip fenced code blocks so examples inside code fences are not checked as prose."""
    return re.sub(r"^```.*?^```", "", text, flags=re.S | re.M)


def resolve_resource(res, skill_dir):
    """Resolve a resources: entry to an absolute path for existence checking."""
    p = strip_comment(res)
    if not p:
        return None, None, None
    if p.startswith("./"):
        return os.path.join(skill_dir, p[2:]), None, "prefer <SKILL_PATH>/ over ./"
    if p.startswith("../"):
        return None, "escapes skill directory", None
    if p.startswith("<SKILL_PATH>/"):
        return os.path.join(skill_dir, p[len("<SKILL_PATH>/"):]), None, None
    if p.startswith("$"):
        m = re.match(r"^\$([A-Za-z_][A-Za-z0-9_]*)(/.*)?$", p)
        if not m:
            return None, f"unparseable env var path: {p}", None
        base = os.environ.get(m.group(1))
        if not base:
            return None, None, f"${m.group(1)} not set in env (skipped existence check)"
        return base + (m.group(2) or ""), None, None
    if p.startswith("~"):
        return os.path.expanduser(p), None, None
    return os.path.join(skill_dir, p), None, None


def check_layout():
    """Check bucket structure at skills/ root and duplicate names across active buckets.

    Needed because do-stow.sh flattens active buckets into one agent skills directory.
    """
    for entry in sorted(os.listdir(SKILLS_DIR)):
        full = os.path.join(SKILLS_DIR, entry)
        if not os.path.isdir(full) or entry.startswith("."):
            continue
        if entry not in ALL_BUCKETS:
            add("ERR", entry, "layout", "unbucketed directory at skills/ root")

    # Deprecated skills should not carry a redundant .disabled suffix.
    dep_dir = os.path.join(SKILLS_DIR, "deprecated")
    if os.path.isdir(dep_dir):
        for entry in sorted(os.listdir(dep_dir)):
            if entry.endswith(".disabled"):
                add("ERR", entry, "layout", "deprecated/ skills do not need .disabled suffix")

    # Collect active skills and flag duplicates across buckets.
    seen = {}
    skills = []
    for bucket in ACTIVE_BUCKETS:
        bucket_dir = os.path.join(SKILLS_DIR, bucket)
        if not os.path.isdir(bucket_dir):
            continue
        for entry in sorted(os.listdir(bucket_dir)):
            skill_dir = os.path.join(bucket_dir, entry)
            if not os.path.isdir(skill_dir) or entry.startswith("."):
                continue
            disabled = entry.endswith(".disabled")
            name = entry[:-len(".disabled")] if disabled else entry
            if name in seen:
                add("ERR", name, "layout", f"duplicate skill in '{seen[name]}' and '{bucket}'")
            else:
                seen[name] = bucket
            skills.append((bucket, name, skill_dir))
    return skills


def audit_skill(name, skill_dir):
    """Run frontmatter, resources, scripts, isolation, and budget checks on one skill."""
    md = os.path.join(skill_dir, "SKILL.md")
    if not os.path.isfile(md):
        add("ERR", name, "frontmatter", "missing SKILL.md")
        return

    with open(md, encoding="utf-8") as fh:
        text = fh.read()
    total_lines = len(text.splitlines())

    # 1. Frontmatter
    fm = parse_frontmatter(text)
    if isinstance(fm, tuple) and fm[0] == "DOCEND":
        add("ERR", name, "frontmatter", f"bare '...' at line {fm[1]} ends YAML early")
        return
    if fm is None:
        add("ERR", name, "frontmatter", "missing or unterminated YAML frontmatter")
        return

    for field in REQUIRED_FIELDS:
        if field not in fm or fm[field] in ("", []):
            add("ERR", name, "frontmatter", f"missing required field: {field}")

    if fm.get("name") and fm["name"] != name:
        add("ERR", name, "frontmatter", f"name '{fm['name']}' != directory '{name}'")
    if fm.get("version") and not SEMVER.match(str(fm["version"])):
        add("ERR", name, "frontmatter", f"version not SemVer: {fm['version']}")
    for d in ("created_at", "updated_at"):
        if fm.get(d) and not ISODATE.match(str(fm[d])):
            add("ERR", name, "frontmatter", f"{d} not ISO 8601: {fm[d]}")

    kind = fm.get("kind")
    if kind and kind not in VALID_KINDS:
        add("ERR", name, "frontmatter", f"invalid kind '{kind}' (valid: {'|'.join(sorted(VALID_KINDS))})")

    # 2. Line budget (advisory warning only)
    if total_lines > BUDGET:
        add("WARN", name, "budget", f"SKILL.md is {total_lines} lines (ceiling {BUDGET})")

    # 3. Scripts
    scripts_dir = os.path.join(skill_dir, "scripts")
    scripts = []
    if os.path.isdir(scripts_dir):
        for root, _, files in os.walk(scripts_dir):
            scripts += [os.path.join(root, f) for f in files]

    if kind == "guidance" and scripts:
        add("ERR", name, "scripts", f"guidance skill has {len(scripts)} script(s) — must have zero")
    for s in scripts:
        if s.endswith(".sh") and not os.access(s, os.X_OK):
            add("ERR", name, "scripts", f"not executable: {os.path.relpath(s, skill_dir)}")

    # 4. Resources
    for res in fm.get("resources", []) or []:
        path, err, hint = resolve_resource(res, skill_dir)
        if err:
            add("ERR", name, "resources", f"{strip_comment(res)} — {err}")
        elif path and not os.path.exists(path):
            add("ERR", name, "resources", f"{strip_comment(res)} — does not exist")
        elif hint:
            add("WARN", name, "resources", f"{strip_comment(res)} — {hint}")

    # 5. Runtime isolation & tool portability
    for t in fm.get("tools", []) or []:
        tool = strip_comment(t)
        if tool in AGENT_PRIMITIVES:
            add("ERR", name, "isolation", f"tools: '{tool}' is an agent primitive, not a binary")

    body = prose_only(text)
    if re.search(r"/home/[a-z][a-z0-9_-]*/", body):
        add("ERR", name, "isolation", "hardcoded /home/<user>/ path — use <SKILL_PATH> or env var")
    if name != "dotfiles-management" and "~/dotfiles" in body:
        add("ERR", name, "isolation", "references ~/dotfiles path — skills must be self-contained at runtime")


def check_timeline():
    """Verify skills/TIMELINE.yaml matches disk via generate_timeline.py --check."""
    gen = os.path.join(SCRIPT_DIR, "generate_timeline.py")
    if not os.path.isfile(gen):
        add("ERR", "TIMELINE.yaml", "timeline", "generate_timeline.py not found")
        return
    res = subprocess.run(
        [sys.executable, gen, "--skills-dir", SKILLS_DIR, "--check"],
        capture_output=True,
        text=True,
    )
    if res.returncode != 0:
        add("ERR", "TIMELINE.yaml", "timeline", "out of date — run skill-manager.sh timeline")


def main():
    targets = [a for a in sys.argv[1:] if not a.startswith("-")]
    if not os.path.isdir(SKILLS_DIR):
        print(f"error: skills dir not found: {SKILLS_DIR}", file=sys.stderr)
        return 2

    all_skills = check_layout()
    if not targets:
        check_timeline()

    audited = 0
    for _, name, skill_dir in all_skills:
        if targets and name not in targets:
            continue
        audit_skill(name, skill_dir)
        audited += 1

    if targets and audited == 0:
        print(f"error: no such active skill: {', '.join(targets)}", file=sys.stderr)
        return 2

    errs = [f for f in findings if f[0] == "ERR"]
    warns = [f for f in findings if f[0] == "WARN"]

    width = max((len(f[1]) for f in findings), default=0)
    for sev, skill, check, msg in sorted(findings, key=lambda f: (f[0] != "ERR", f[1], f[2])):
        print(f"{sev:4} {skill:<{width}}  {check:<11}  {msg}")

    print(
        f"— {audited} active skills audited · {len(errs)} errors · {len(warns)} warnings",
        file=sys.stderr,
    )
    return 1 if errs else 0


if __name__ == "__main__":
    sys.exit(main())

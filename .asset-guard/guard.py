#!/usr/bin/env python3
"""Reject generated files and new Git LFS pointers before they reach the remote."""

from pathlib import Path
import io
import os
import shutil
import subprocess
import sys

# The existing tree and its history remain available. Deletions are always OK.
BASE = "1b84bcd760c10cb4fbe0b380baf57a422f90a21f"
HERE = Path(__file__).resolve().parent
START = "# BEGIN asset guard"
END = "# END asset guard"
HEADER = "# Managed by .asset-guard/guard.py"


def git(*args, data=None):
    return subprocess.check_output(["git", "--no-replace-objects", *args], input=data)


def policy():
    # The installed snapshot works even on branches without the guard files.
    path = HERE / "asset-guard.rules"
    if not path.exists():
        path = HERE.parent / ".gitignore"
    text = path.read_text(encoding="utf-8")
    if text.count(START) != 1 or text.count(END) != 1:
        sys.exit("Missing asset guard rules. Restore the policy before continuing.")
    block = text.split(START, 1)[1].split(END, 1)[0]
    rules = [line for line in block.splitlines() if line and not line.startswith("#")]
    if not rules or any(not line.startswith("/") for line in rules):
        sys.exit("Expected rooted file patterns in the asset guard block.")
    return rules


def lfs_paths(raw):
    # Use committed/staged bytes, never smudged working files or network calls.
    paths = {}
    fields = iter(raw.split(b"\0"))
    for header in fields:
        if header.strip():
            _, mode, _, oid, _ = header.split()
            path = next(fields)
            if mode.startswith(b"100"):
                paths.setdefault(oid, set()).add(path)
    if not paths:
        return set()
    sizes = git("cat-file", "--batch-check=%(objectname) %(objectsize)",
                data=b"\n".join(paths) + b"\n")
    small = [oid for oid, size in (line.split() for line in sizes.splitlines())
             if 100 <= int(size) <= 1024]
    if not small:
        return set()
    stream = io.BytesIO(git("cat-file", "--batch", data=b"\n".join(small) + b"\n"))
    bad = set()
    for oid in small:
        size = int(stream.readline().split()[-1])
        blob = stream.read(size + 1)
        if blob.startswith((b"version https://git-lfs.github.com/spec/v1",
                            b"version https://hawser.github.com/spec/v1")):
            bad.update(paths[oid])
    return bad


def check(tips=None):
    if tips is None:
        cmd = ["diff", "--cached"]
    else:
        if not tips:
            return
        if git("rev-parse", "--is-shallow-repository").strip() == b"true":
            sys.exit("Asset guard needs complete history. Fetch with git fetch --unshallow.")
        # Scan every introduced commit, even if its output was deleted later.
        cmd = ["log", "--root", "--format=", "--full-history",
               "--diff-merges=first-parent", *tips, "^" + BASE]
    cmd += ["-z", "--no-renames", "--diff-filter=AMT", "--no-ext-diff", "--no-textconv"]
    patterns = [":(top,glob,icase)" + p[1:] for p in policy()]
    bad = set(git(*cmd, "--name-only", "--", *patterns).split(b"\0")) - {b""}
    bad.update(lfs_paths(git(*cmd, "--raw", "--no-abbrev", "--")))
    if bad:
        print(f"Asset guard blocked {len(bad)} generated or LFS path(s).", file=sys.stderr)
        for path in sorted(bad)[:15]:
            print("  " + os.fsdecode(path), file=sys.stderr)
        sys.exit("Keep these files local. See .asset-guard/README.md before retrying.")


def install():
    os.chdir(HERE.parent)
    if subprocess.run(["git", "config", "--get", "core.hooksPath"], capture_output=True).returncode == 0:
        sys.exit("Custom core.hooksPath configured. Integrate the guard with your existing hooks.")
    hooks = Path(os.fsdecode(git("rev-parse", "--git-common-dir").strip())) / "hooks"
    hooks.mkdir(exist_ok=True)
    rules = "\n".join([START, *policy(), END, ""]).encode()
    files = {"asset-guard.rules": rules, "asset-guard.py": Path(__file__).read_bytes()}
    for name, mode in (("pre-commit", "staged"), ("pre-push", "push")):
        target = hooks / name
        if target.exists():
            old = target.read_text(encoding="utf-8")
            standard = (name == "pre-push" and len(old.splitlines()) == 3
                        and old.startswith("#!/bin/sh\ncommand -v git-lfs ")
                        and old.strip().endswith('git lfs pre-push "$@"'))
            if HEADER not in old and not standard:
                sys.exit(f"Existing custom hook at {target}. Merge it manually.")
            if standard and not (hooks / "pre-push.before-asset-guard").exists():
                shutil.copy2(target, hooks / "pre-push.before-asset-guard")
        script = f'''#!/bin/sh
{HEADER}
set -eu
if command -v python >/dev/null 2>&1; then py=python; else py=python3; fi
exec "$py" -I "$(dirname "$0")/asset-guard.py" {mode} "$@"
'''
        files[name] = script.encode()
    for name, data in files.items():
        tmp = hooks / (name + ".installing")
        tmp.write_bytes(data)
        tmp.chmod(0o755)
        tmp.replace(hooks / name)
    print("Installed shared asset guards in", hooks.resolve())


def push():
    # Git LFS must receive the original pre-push arguments and ref stream.
    data = sys.stdin.buffer.read()
    tips = {row.split()[1].decode("ascii") for row in data.splitlines() if row.strip()}
    check(sorted(tip for tip in tips if tip.strip("0")))
    if shutil.which("git-lfs"):
        return subprocess.run(["git", "lfs", "pre-push", *sys.argv[2:]], input=data).returncode
    if (HERE / "pre-push.before-asset-guard").exists():
        sys.exit("This clone requires Git LFS. Install git-lfs before pushing.")
    return 0


if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else ""
    if mode == "install":
        install()
    elif mode == "staged":
        check()
    elif mode == "history":
        check(["HEAD"])
    elif mode == "push":
        sys.exit(push())
    else:
        sys.exit("Usage: python -I .asset-guard/guard.py install | staged | history")

#!/usr/bin/env python3
"""Compare shared files in a downstream checkout with two local template commits."""

import argparse
import hashlib
import os
from pathlib import Path
import re
import stat
import subprocess


SHARED = (
    "AGENTS.md", "CLAUDE.md", "GEMINI.md", ".git-hooks", ".claude", ".codex",
    ".gemini", ".github/workflows/openspec-gate.yml", "scripts/install-codex-prompts.sh",
    "workflow/hooks", "workflow/procedures", "workflow/scripts", "workflow/templates",
    "workflow/tests", "openspec/specs/multi-tool-adapters/spec.md",
    "openspec/specs/post-implementation-verification/spec.md",
    "openspec/specs/session-handover/spec.md", "openspec/specs/task-registry/spec.md",
    "openspec/specs/workflow-governance/spec.md",
    "openspec/specs/workflow/workspace-governance/spec.md",
)
MARKER = "# Upstream template: app.dev-template@"


def read_file(root, name):
    """Open each component without following links, including the config file."""
    directory = os.open(root, os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW)
    try:
        *parents, leaf = name.split("/")
        for parent in parents:
            child = os.open(parent, os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW,
                            dir_fd=directory)
            os.close(directory)
            directory = child
        fd = os.open(leaf, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK, dir_fd=directory)
        with os.fdopen(fd, "rb") as stream:
            mode = os.fstat(fd).st_mode
            if not stat.S_ISREG(mode):
                raise ValueError(f"expected regular file: {name}")
            return ("100755" if mode & stat.S_IXUSR else "100644"), stream.read()
    finally:
        os.close(directory)


def working_file(root, name):
    try:
        mode, data = read_file(root, name)
    except FileNotFoundError:
        return None
    header = f"blob {len(data)}\0".encode()
    return mode, hashlib.sha1(header + data).hexdigest()


def snapshot(template, revision):
    def git(*args):
        env = {k: v for k, v in os.environ.items() if not k.startswith("GIT_")}
        env.update(GIT_NO_LAZY_FETCH="1", GIT_ALLOW_PROTOCOL="", GIT_NO_REPLACE_OBJECTS="1")
        return subprocess.check_output(["git", "--git-dir", str(template / ".git"), *args],
                                       env=env)

    if not re.fullmatch("[0-9a-f]{40}", revision) or git("cat-file", "-t", revision) != b"commit\n":
        raise ValueError(f"expected full local template commit SHA, got {revision!r}")
    files = {}
    for entry in git("ls-tree", "-rz", "--full-tree", revision, "--", *SHARED).split(b"\0"):
        if not entry:
            continue
        info, name = entry.decode().split("\t", 1)
        mode, kind, oid = info.split()
        if (mode not in ("100644", "100755") or kind != "blob" or not name.isprintable()
                or any(p in ("", ".", "..", ".git") for p in name.split("/"))):
            raise ValueError(f"unsupported template entry: {name!r}")
        files[name] = (mode, oid)
    if "AGENTS.md" not in files:
        raise ValueError(f"missing AGENTS.md at {revision}")
    return files


def change(old, new):
    if old == new:
        return "-"
    return "A" if old is None else "D" if new is None else "M"


def compare(args):
    _, config = read_file(args.target, "openspec/config.yaml")
    markers = [line.rstrip() for line in config.decode().splitlines()
               if line.startswith("# Upstream template:")]
    if len(markers) != 1 or not markers[0].startswith(MARKER):
        raise ValueError(f"expected one '{MARKER}<commit>' in openspec/config.yaml")
    base = markers[0][len(MARKER):]
    original = snapshot(args.template, base)
    reviewed = snapshot(args.template, args.commit)
    print(f"Recorded {base}  Reviewed {args.commit}  Target {args.target.absolute()}")
    print("upstream\tlocal\tresult\tpath")
    for name in sorted(original.keys() | reviewed.keys()):
        before, after = original.get(name), reviewed.get(name)
        local = working_file(args.target, name)
        upstream_change, local_change = change(before, after), change(before, local)
        if before == after == local:
            continue
        if before == after:
            result = "local"
        elif before == local:
            result = "upstream"
        else:
            result = "already-applied" if local == after else "overlap"
        print(upstream_change, local_change, result, name, sep="\t")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--target", type=Path, default=Path.cwd(), help="downstream root (default cwd)")
    parser.add_argument("--template", required=True, type=Path, help="local template checkout")
    parser.add_argument("--commit", required=True, help="reviewed full template commit SHA")
    try:
        compare(parser.parse_args())
    except (ValueError, OSError, subprocess.CalledProcessError) as error:
        parser.error(str(error))

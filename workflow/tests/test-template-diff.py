#!/usr/bin/env python3
"""Exercise the template comparison CLI in isolated local repositories."""

import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest


SCRIPT = Path(__file__).resolve().parents[1] / "scripts/template-diff.py"


def write(path, text):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text)


class TemplateDiff(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.template = Path(temp.name) / "template"
        self.target = Path(temp.name) / "app"
        self.template.mkdir()
        self.git("init", "--quiet")
        for root in (self.template, self.target):
            for name in ("AGENTS.md", "GEMINI.md", "CLAUDE.md", "workflow/scripts/x",
                         "workflow/hooks/remove", "workflow/procedures/common.md"):
                write(root / name, "original")
        self.base = self.commit()
        self.config = self.target / "openspec/config.yaml"
        write(self.config, f"# Upstream template: app.dev-template@{self.base}\n")

    def git(self, *args):
        env = {k: v for k, v in os.environ.items() if not k.startswith("GIT_")}
        env.update(GIT_CONFIG_GLOBAL=os.devnull, GIT_CONFIG_NOSYSTEM="1")
        return subprocess.check_output(
            ["git", "-c", "core.hooksPath=/dev/null", "-c", "user.name=Fixture",
             "-c", "user.email=test@example.org", *args],
            cwd=self.template, env=env, text=True).strip()

    def commit(self):
        self.git("add", ".")
        self.git("commit", "-qm", "fixture")
        return self.git("rev-parse", "HEAD")

    def compare(self, commit, expected=0, *args):
        output = subprocess.run(
            [sys.executable, SCRIPT, "--template", self.template, "--commit", commit, *args],
            cwd=self.target, text=True, capture_output=True)
        self.assertEqual(output.returncode, expected, output.stderr)
        return output.stdout.splitlines()[2:]

    def test_three_way(self):
        write(self.template / "AGENTS.md", "updated")
        write(self.target / "AGENTS.md", "custom")
        (self.target / "CLAUDE.md").unlink()
        for root in (self.template, self.target):
            write(root / "GEMINI.md", "adopted")
        write(self.template / "openspec/specs/workflow-governance/spec.md", "new")
        for name in ("src/app.py", "openspec/specs/payments/spec.md", "workflow/state/status.md"):
            write(self.template / name, "ignored")
        (self.template / "workflow/hooks/remove").unlink()
        (self.target / "workflow/scripts/x").chmod(0o755)
        write(self.target / "workflow/scripts/product", "ignored")
        reviewed = self.commit()
        write(self.template / "AGENTS.md", "uncommitted")
        snapshot = lambda: {p: p.read_bytes() for p in self.target.rglob("*") if p.is_file()}
        before = snapshot()
        self.assertEqual(self.compare(reviewed, 0, "--target", self.target), [
            "M\tM\toverlap\tAGENTS.md",
            "-\tD\tlocal\tCLAUDE.md",
            "M\tM\talready-applied\tGEMINI.md",
            "A\t-\tupstream\topenspec/specs/workflow-governance/spec.md",
            "D\t-\tupstream\tworkflow/hooks/remove",
            "-\tM\tlocal\tworkflow/scripts/x",
        ])
        self.assertEqual(snapshot(), before)

    def test_exact_commits_only(self):
        self.assertEqual(self.compare(self.base), [])
        for invalid in ("HEAD", self.base[:8], "f" * 40, self.git("rev-parse", "HEAD^{tree}")):
            self.compare(invalid, 2)
        marker = self.config.read_text()
        for invalid in ("", marker * 2, marker.replace(self.base, "<commit>")):
            write(self.config, invalid)
            self.compare(self.base, 2)

    def test_refuse_links(self):
        for name in ("AGENTS.md", "workflow", "openspec/config.yaml"):
            path = self.target / name
            saved = path.rename(path.with_suffix(".original"))
            path.symlink_to(saved)
            self.compare(self.base, 2)
            path.unlink()
            saved.rename(path)
        (self.template / "workflow/scripts/link").symlink_to("x")
        self.compare(self.commit(), 2)


if __name__ == "__main__":
    unittest.main()

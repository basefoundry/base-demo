"""The selection record and its materialized consumers must never drift."""
import json
import re
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]


class InputsTests(unittest.TestCase):
    def supported_base(self):
        document = json.loads((ROOT / ".release/supported-dependencies.json").read_text())
        return document["components"]["base"]

    def check(self, root):
        return subprocess.run(["python3", str(ROOT / "bin/base-demo-dependencies"), "--repo", str(root), "--check"],
                              capture_output=True, text=True)

    def test_current_inputs_match(self):
        result = self.check(ROOT)
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_materialized_drift_fails(self):
        for filename in ("install.sh", "pyproject.toml", "uv.lock", ".release/release-bom.json"):
            with self.subTest(filename=filename), tempfile.TemporaryDirectory() as temp:
                root = Path(temp)
                (root / ".release").mkdir()
                for name in ("install.sh", "pyproject.toml", "uv.lock", ".release/release-bom.json",
                             ".release/supported-dependencies.json"):
                    shutil.copyfile(ROOT / name, root / name)
                path = root / filename
                text = path.read_text()
                if filename == "install.sh":
                    current = self.supported_base()["version"]
                    text = text.replace(f"BASE_RELEASE_REF:-v{current}", "BASE_RELEASE_REF:-v1.9.0")
                elif filename == "pyproject.toml":
                    text = text.replace("base-cli==0.5.1", "base-cli==0.5.0")
                elif filename == "uv.lock":
                    text = text.replace('name = "base-cli"\nversion = "0.5.1"', 'name = "base-cli"\nversion = "0.5.0"')
                else:
                    document = json.loads(text)
                    document["components"][1]["commit"] = "f" * 40
                    text = json.dumps(document)
                path.write_text(text)
                result = self.check(root)
                self.assertNotEqual(result.returncode, 0)
                self.assertIn("does not match", result.stderr)

    def test_installer_library_selection_drift_fails(self):
        pins = json.loads((ROOT / ".release/supported-dependencies.json").read_text())["components"]["base-bash-libs"]
        for name, current, replacement in (
            ("BASE_BASH_LIBS_RELEASE_REF", "v" + pins["version"], "v0.0.0"),
            ("BASE_BASH_LIBS_RELEASE_COMMIT", pins["commit"], "f" * 40),
        ):
            with self.subTest(name=name), tempfile.TemporaryDirectory() as temp:
                root = Path(temp)
                (root / ".release").mkdir()
                for filename in ("install.sh", "pyproject.toml", "uv.lock", ".release/release-bom.json",
                                 ".release/supported-dependencies.json"):
                    shutil.copyfile(ROOT / filename, root / filename)
                installer = root / "install.sh"
                installer.write_text(installer.read_text().replace(f"{name}:-{current}", f"{name}:-{replacement}"))
                result = self.check(root)
                self.assertNotEqual(result.returncode, 0)
                self.assertIn(f"installer {name} does not match supported inputs", result.stderr)

    def test_github_outputs_are_only_validated_scalars(self):
        result = subprocess.run(["python3", str(ROOT / "bin/base-demo-dependencies"), "--github-output"],
                                capture_output=True, text=True, check=True)
        output = dict(line.split("=", 1) for line in result.stdout.splitlines())
        self.assertEqual(output["base_version"], self.supported_base()["version"])
        self.assertEqual(output["base_cli_version"], "0.5.1")
        self.assertEqual(len(output["base_commit"]), 40)

    def test_extended_lane_pin_matches_documented_references(self):
        workflow = (ROOT / ".github/workflows/scenarios.yml").read_text()
        match = re.search(
            r"- lane: extended-v1\.10\s+base: ([0-9a-f]{40})",
            workflow,
        )
        self.assertIsNotNone(match)
        extended = match.group(1)
        stable = json.loads(
            (ROOT / ".release/supported-dependencies.json").read_text()
        )["components"]["base"]["commit"]
        documented = set()
        for filename in (
            "docs/trust-scenarios.md",
            "docs/workspace-scenarios.md",
        ):
            with self.subTest(filename=filename):
                text = (ROOT / filename).read_text()
                self.assertIn(extended, text)
                documented.update(re.findall(r"\b[0-9a-f]{40}\b", text))
        self.assertEqual(documented, {stable, extended})


if __name__ == "__main__":
    unittest.main()

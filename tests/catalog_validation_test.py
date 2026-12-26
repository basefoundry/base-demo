"""Check the extracted baseline layer through its public validation helper."""

from __future__ import annotations

import copy
import json
import os
import shlex
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CATALOG = json.loads((ROOT / "services/catalog.json").read_text())
REQUIRED = {row["name"] for row in CATALOG["services"]}


class CatalogValidationTests(unittest.TestCase):
    def check(self, payload, *, compact=False, raw=False):
        with tempfile.TemporaryDirectory(
            prefix="base-demo-catalog-check-"
        ) as temporary:
            root = Path(temporary)
            (root / "services").mkdir()
            text = (
                payload
                if raw
                else json.dumps(
                    payload,
                    indent=None if compact else 2,
                    separators=(",", ":") if compact else None,
                )
            )
            (root / "services/catalog.json").write_text(text)
            (root / "README.md").write_text("Explanatory prose is freely reworded.\n")
            return subprocess.run(
                [
                    sys.executable,
                    str(ROOT / "tests/validate_catalog.py"),
                    "--repo",
                    str(root),
                ],
                capture_output=True,
                text=True,
                check=False,
                env={**os.environ, "PYTHONDONTWRITEBYTECODE": "1"},
            )

    def assert_rejected(self, payload, message, *, raw=False):
        result = self.check(payload, raw=raw)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn(message, result.stderr)
        self.assertNotIn("Traceback", result.stderr)

    def test_valid_pretty_compact_and_explanatory_text_are_equivalent(self):
        for compact in (False, True):
            with self.subTest(compact=compact):
                payload = copy.deepcopy(CATALOG)
                payload["description"] = (
                    "Arbitrary explanatory prose; pins are owned elsewhere."
                )
                result = self.check(payload, compact=compact)
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertIn("catalog baseline validation passed", result.stdout)

    def test_failed_helper_stops_the_actual_shell_orchestration_guard(self):
        with tempfile.TemporaryDirectory(
            prefix="base-demo-catalog-guard-"
        ) as temporary:
            root = Path(temporary)
            (root / "services").mkdir()
            payload = copy.deepcopy(CATALOG)
            payload["services"][0]["required"] = False
            (root / "services/catalog.json").write_text(json.dumps(payload))
            guard = next(
                line
                for line in (ROOT / "tests/validate.sh").read_text().splitlines()
                if line.startswith("python3 tests/validate_catalog.py")
            )
            guard = guard.replace(
                "tests/validate_catalog.py",
                shlex.quote(str(ROOT / "tests/validate_catalog.py"))
                + " --repo "
                + shlex.quote(str(root)),
            )
            result = subprocess.run(
                ["bash", "-c", guard + "\nprintf NEXT_CHECK_REACHED\n"],
                capture_output=True,
                text=True,
                check=False,
            )
            self.assertNotEqual(result.returncode, 0)
            self.assertNotIn("NEXT_CHECK_REACHED", result.stdout)
            self.assertIn("must remain required: true", result.stderr)

    def test_every_required_fixture_is_checked_by_its_name(self):
        for name in REQUIRED:
            with self.subTest(name=name):
                payload = copy.deepcopy(CATALOG)
                payload["services"] = [
                    row for row in payload["services"] if row["name"] != name
                ]
                self.assert_rejected(payload, "does not declare")

    def test_malformed_json_and_schema_have_actionable_failures(self):
        self.assert_rejected("{invalid json", "not valid JSON", raw=True)
        for payload, message in (
            ([], "root must be an object"),
            ({"services": {}}, "services must be an array"),
        ):
            with self.subTest(message=message):
                self.assert_rejected(payload, message)
        payload = copy.deepcopy(CATALOG)
        payload["services"][0]["required"] = "yes"
        self.assert_rejected(payload, ".required must be a boolean")
        payload = copy.deepcopy(CATALOG)
        payload["services"].append(copy.deepcopy(payload["services"][0]))
        self.assert_rejected(payload, "duplicate name")

    def test_baseline_required_health_port_and_runtime_contracts_remain(self):
        cases = (
            ("project-baseline", "required", False, "must remain required: true"),
            (
                "python-api",
                "health_url",
                None,
                "HTTP service checks must declare health_url",
            ),
            ("python-api", "port", 8021, "python-api port 8020"),
            (
                "demo-console",
                "runtime",
                "other-runtime",
                "demo-console runtime react-vite",
            ),
        )
        for name, field, value, message in cases:
            with self.subTest(name=name, field=field):
                payload = copy.deepcopy(CATALOG)
                row = next(row for row in payload["services"] if row["name"] == name)
                if value is None:
                    row.pop(field)
                else:
                    row[field] = value
                self.assert_rejected(payload, message)


if __name__ == "__main__":
    unittest.main()

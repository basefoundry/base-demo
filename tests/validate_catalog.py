#!/usr/bin/env python3
"""Validate the canonical catalog schema and required representative fixtures."""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "bin"))
from base_demo_environment import load_service_catalog

REQUIRED_SERVICES = (
    "project-baseline",
    "postgres",
    "mysql",
    "redis",
    "go-api",
    "python-api",
    "java-gradle-api",
    "java-maven-api",
    "c-service",
    "cpp-service",
    "demo-console",
)


def validate(root: Path) -> None:
    """Reuse the runtime schema, then check project-specific baseline promises."""
    services = load_service_catalog(root / "services/catalog.json")
    by_name = {service["name"]: service for service in services}
    for name in REQUIRED_SERVICES:
        if name not in by_name:
            suffix = (
                "the project-baseline entry" if name == "project-baseline" else name
            )
            raise ValueError(f"services/catalog.json does not declare {suffix}.")
    if by_name["project-baseline"].get("required") is not True:
        raise ValueError("project-baseline must remain required: true.")
    missing_health_url = [
        service["name"]
        for service in services
        if service.get("check", {}).get("type") == "http"
        and not service.get("health_url")
    ]
    if missing_health_url:
        raise ValueError(
            "HTTP service checks must declare health_url: "
            + ", ".join(missing_health_url)
        )
    if by_name["python-api"].get("port") != 8020:
        raise ValueError("services/catalog.json does not declare python-api port 8020.")
    if by_name["demo-console"].get("runtime") != "react-vite":
        raise ValueError(
            "services/catalog.json does not declare demo-console runtime react-vite."
        )


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--repo", type=Path, default=ROOT)
    args = parser.parse_args()
    try:
        validate(args.repo)
    except (OSError, ValueError) as error:
        print(f"catalog baseline validation: {error}", file=sys.stderr)
        return 1
    print("catalog baseline validation passed")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

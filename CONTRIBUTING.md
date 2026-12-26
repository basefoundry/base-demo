# Contributing to base-demo

Thank you for improving this project.

[Product requirements](docs/product-requirements.md) describe the demo's role,
boundaries and success criteria.

## Platform Boundary

Know the macOS/Ubuntu platform boundary before running validation. macOS is the
supported platform for the full interactive setup, activation, check, doctor,
build, test, and demo loop. Ubuntu/Debian CI validates Base runtime setup, dev-profile prerequisites, and read-only project health checks through
`basectl setup base --yes --no-notify`,
`basectl setup base --profile dev --yes --no-notify`, and
`basectl check --ci base-demo --format json`. Brewfile reconciliation, project
activation shells, and the full walkthrough remain macOS paths in this
repository.

Ubuntu/Debian under WSL2 has a limited read-only/development path when
repositories live inside the WSL filesystem, not under `/mnt/c/...`. It is not
part of the coordinated Base release matrix. WSL2 smoke checks should cover
Base setup plus read-only check/doctor diagnostics, expect
`BASE_PLATFORM=linux-debian` and `BASE_HOST_ENV=wsl2`, and keep native Windows
support out of scope.

See the [Base ecosystem platform, license, and release
policy](https://github.com/basefoundry/base/blob/main/docs/ecosystem-policy.md)
for the shared cross-repository boundary.

## Workflow

1. Create or choose a GitHub issue before starting implementation work.
2. Use one of the standard issue labels: `bug`, `enhancement`,
   `documentation`, `ci`, or `security`.
3. Use a focused branch and pull request for each issue.
4. Update `docs/contracts.md` when adding or changing a binding invariant.
5. Run the project checks before opening or updating a pull request.

Useful commands:

```bash
basectl check base-demo  # macOS interactive path
basectl doctor base-demo  # macOS interactive path
basectl check --ci base-demo --format json  # Ubuntu/Debian read-only project health
basectl trust status base-demo
basectl run base-demo --list
basectl test base-demo --dry-run
basectl trust allow base-demo
basectl test base-demo
basectl build base-demo
```

## Repository validation

`tests/validate.sh` remains the public validation entrypoint. Its focused
`tests/validate_catalog.py` helper reuses the runtime catalog schema and checks
the required representative fixtures by structured name/field values, so JSON
formatting or explanatory text does not become a second schema. Run
`python3 tests/catalog_validation_test.py` for positive/negative catalog-layer
checks; preserve the other release, provider, Compose and build gates when
changing the orchestration script.

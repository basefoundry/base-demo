# Changelog

All notable changes to base-demo will be documented in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and versions are tracked in the repo-root `VERSION` file.

## [Unreleased]

Changes after the latest published release belong here. The release workflow
promotes this section into a dated version heading before tagging.

### Added

- Add a base-demo product requirements document and record the Base 1.11
  documentation-link dispositions.

### Changed

- Use base-bash-libs v2.3.0 for supported dependency checks and scenarios.

- Document exact npm 11.6.0 lockfile generation followed by the unchanged
  npm 10.9.4 consumer's installation, audits, tests and build; distinguish
  lockfile format version from the generator identity (#380).

- Clarified that the demo's Python dependencies remain owned by uv and
  documented the review-gated Base-managed uninstall preview and verification
  commands.

### Fixed

- Prepare and verify the supported base-bash-libs peer before invoking Base
  setup from the release installer; preserve existing developer checkouts and
  reject dirty or mismatched release peers without switching them (#323).
  The historical v0.2.1 installer remains unchanged.

- Keep release assets on an explicit mutable draft until uploaded bytes,
  checksums and release/tag identity pass independent readback, then publish
  that verified release ID and require an immutable response (#388).

- Reject failed or malformed Compose state inspection as service errors instead
  of accepting its output as health or silently skipping an optional service.
  Preserve successful stopped/unavailable optional-service behavior and report
  bounded execution/decoding diagnostics without tracebacks (#370).

### Security

- Refreshed demo-console development dependencies and the locked tooling graph
  to clear current Vite, Vitest/mocker, undici, and parse5 advisories.

## [0.2.1] - 2026-10-10

### Changed

- Aligned the supported ecosystem stack with Base 1.10.0, base-cli 0.5.1,
  and base-bash-libs 2.2.2 at immutable released commits.
- Updated the installer, compatibility BOM inputs, workspace/trust scenarios,
  capability matrix, and current-source documentation for the Base 1.10.0
  release contract.
- Accepted Base 1.10's `needs_verification` state for existing unverified
  workspaces in CI and the walkthrough, while preserving explicit readiness
  state validation.

## [0.2.0] - 2026-09-28

### Changed

- Aligned current source with the supported Base 1.9.0, base-cli 0.4.3 and
  base-bash-libs 2.1.0 input contract, with exact macOS/Ubuntu CI revisions and
  live final-candidate evidence binding outside the tracked tree.
- Added disposable workspace selection, failure/skip, fail-fast and targeted
  recovery scenarios, with separate stable and exact-candidate boundaries.

- Added isolated stable/candidate trust scenarios for denial, invalidation,
  revocation, runtime verification and independent IDE consent, with explicit
  Base v1.9 historical-revocation limitations.

- Made release BOM publication fail closed on incomplete participants, stale
  pins, inconsistent platforms, and missing exact-commit hosted evidence.

- Corrected the public bootstrap to a checksum-verified, immutable source
  installer, with explicit historical-release limitations and contract tests
  against the actual downloaded script.

- Align the locked project dependency and source-compatibility CI checkout
  with the released `base-cli` `0.4.3` provider.

- Pinned the release installer to reviewed Base and base-demo revisions, made
  checksum and existing-checkout validation fail closed, and added explicit
  `--dev`/`BASE_DEMO_DEV_MODE` support for contributor workspaces.
- Added a pinned Vitest/React Testing Library demo-console suite covering
  catalog loading, rendering, failure states, accessibility discovery, and
  summary semantics, and made it part of local and hosted validation.
- Moved the current release identity into a top-of-page README version strip
  with the matching release and release-policy links.
- Aligned the README badge strip with Base's tests, platform, and version
  ordering.

## [0.1.0] - 2026-08-25

### Added

- Added `docs/representative-environment.md` to define the reduced-scale
  medium-company environment direction and issue train.
- Added the `services` manifest command backed by `services/catalog.json` for
  representative environment lifecycle status and checks.
- Added JSON-modeled `dev`, `staging`, and `prod` environment configuration
  with an `environments` inspection and validation command.
- Added `infra/compose.yaml` with representative Postgres, MySQL, and Redis
  dependencies managed through the `services` command.
- Added `services/go-api` as a tiny Go HTTP API and the representative
  Dockerized app service on port 8010.
- Added `services/python-api` as a tiny standard-library Python HTTP API on
  port 8020, including native process lifecycle wiring in the `services`
  command.
- Added Java Gradle and Maven HTTP API fixtures on ports 8030 and 8040, with
  Brewfile, service catalog, lifecycle, and build target wiring.
- Added native C and C++ service fixtures on ports 8050 and 8060 with
  Makefile-backed build scripts and command health checks.
- Added `services/demo-console`, a React/Vite operational UI on port 8070 for
  browsing the representative service catalog.
- Integrated the representative environment into the main `basectl demo`
  walkthrough with service checks, dry-run startup, environment validation, and
  expanded build-target discovery.
- Documented the MIT license decision in the README.
- Added repo-local agent guidance, a project skills index, and a reusable
  Base-backed installer script.
- Added `health.required_env: [BASE_DEMO_ENV]` to the manifest; `basectl check`
  now reports the variable missing until `basectl activate` is run.
- Added `.ai-context/` directory for `basectl export-context` with overview and
  manifest contract documentation.
- Added build section to the manifest with an `info` target backed by
  `src/build-info.sh`; demonstrated in the build-target demo step.
- Added `.mise.toml` declaring Python 3.13 and a `validate` task; wired into the
  manifest via `mise: .mise.toml` so `basectl setup` installs tool versions.
- Added `.github/pull_request_template.md` for consistent PR descriptions.
- Added WSL2 readiness guidance for the Ubuntu/Debian Base path and exposed
  `BASE_HOST_ENV` in the demo `env` command.
- Added `docs/tooling-testbed.md` and a tooling PR-train plan to separate
  active baseline tools from optional wrappers, reference-only examples, and
  future Base contracts.
- Added optional `justfile` and `Taskfile.yml` wrappers that delegate common
  check, test, build, demo, and service status tasks to `basectl`.
- Added reference-only direnv, asdf, chezmoi, and dotbot examples under
  `examples/tooling/env-dotfiles/`.
- Added read-only mani, gita, vcs2l, and west examples under
  `examples/tooling/multi-repo/`.
- Added `basectl repo init --agent-ready --dry-run` and
  `basectl repo check --agent-ready` coverage for repo-local agent guidance.
- Added workspace onboarding and agent-brief coverage for the peer
  `base`/`base-demo` layout.
- Added `basectl history --report` coverage for the local activity report
  observability path.
- Added contributor workflow guidance for `basectl gh issue readiness` and
  `basectl gh branch stale`.
- Added CI coverage for `basectl onboard base-demo --dry-run` so the
  recommended onboarding preview is executed, not only string-matched.
- Added the base-cli provider policy documentation and a dedicated source-
  checkout compatibility CI job while preserving the locked wheel path.

### Changed

- Restricted push validation to `main` while preserving pull-request
  validation, and added per-PR/ref concurrency cancellation without renaming
  the existing validation jobs.
- Replaced the resolved onboarding limitation with the current continuation
  contract and CI execution of the supported Base test that proves Doctor
  findings do not prevent project discovery and trust status.
- Aligned AI context with locked `base-cli==0.4.2`, corrected modeled
  environment claims, and expanded environment validation to enforce nested
  URL, logging, service, infrastructure, port, catalog, and Compose contracts.

- Made the React/Vite console a required compiled CI artifact on macOS and
  Ubuntu, added a moderate-severity npm audit gate, and refreshed the lockfile
  to remove known `nanoid` and `postcss` advisories.

- Bound Compose ports to loopback, removed fixed container names, and scoped
  Compose project identities to the checkout and active environment, with an
  explicit automation override and documented disposable-image/credential
  boundaries.

- Align the declared and CI base-cli provider with the released `0.4.2`
  framework version.

- Declared `base-cli==0.4.1` explicitly in the uv-managed Python project
  environment so the reference CLI has a reproducible framework dependency.
- Aligned Brewfile documentation with the current `mise`, Gradle, and Maven
  dependency set.
- Clarified the `BASE_DEMO_ENV` health-check story across README, demo text,
  and AI context: activated shells and CI are the green path, while missing
  pre-activation state is an intentional diagnostic example.
- Rewrote `lib/python/base_demo_cli/__main__.py` to use the `base_cli.App`
  pattern (`@app.command()`, `base_cli.Context`) instead of raw Click.

### Fixed

- Routed canonical and custom service catalogs through one structural and
  typed-field validator so malformed input returns concise path-specific usage
  errors instead of Python tracebacks.
- Provisioned Node 22.22.0/npm 10.9.4 through the supported mise setup path
  and made `basectl test` reconcile locked demo-console dependencies before
  validation, with actionable setup and dependency diagnostics.
- Made multi-service lifecycle starts fail fast and roll back invocation-owned
  resources, with restart preflight and abort behavior that cannot launch a
  replacement after PID-ownership or stop failure.
- Contained process state and logs within the configured service-state
  directory by rejecting unsafe catalog slugs and symlinks, enforcing `0600`
  permissions, and replacing complete state files atomically.
- Made process lifecycle state identity-aware, waited for bounded startup
  readiness, refused mismatched PID signaling, and reclassified native fixtures
  as portless process-health examples.
- Applied validated environment service and infrastructure selection to every
  services operation and blocked lifecycle mutations for modeled staging and
  production examples.
- Redacted secret-bearing `BASE_*` values from the Python environment
  inspection command and the walkthrough while limiting raw output to the
  documented public diagnostics.
- Kept the non-interactive observability walkthrough compatible with Base's
  terminal Markdown and machine-readable history-report renderings.
- Fixed `src/manifest.sh` grep pattern to include `project:` and `  name:` so
  the project name section appears in `basectl run base-demo manifest` output.
- Fixed `demo/demo.sh` function definition order so `discovery_step` and
  `diagnostics_step` are defined before `activation_step` calls them.

### CI

- Promoted the Base-backed validation jobs to the merged Base v2.0.0 GA
  revision and the immutable base-bash-libs v2.0.0 release commit.
- Updated Base-backed CI to exercise the explicit `project.languages` manifest
  contract from the Base v1.8.0 release with the compatible base-bash-libs
  v2.0.0 pin.
- Added read-only `basectl devcontainer` and `basectl devenv-report` JSON
  checks so Base-generated environment compatibility stays visible on macOS and
  Ubuntu CI.
- Added the Base issue-branch policy workflow required by the Base v1.8.0 repo
  baseline.
- Switched the documented CI-safe project health command from the compatibility
  `basectl ci check` alias to `basectl check --ci`.
- Pinned Base clone to `v0.4.4` tag to prevent master HEAD changes from
  breaking CI.
- Added `brew install bash` before `basectl setup` to satisfy the Bash 4.2+
  requirement on macOS GitHub Actions runners.
- Replaced feature-detection gate with unconditional Base-backed validation steps.
- Added `BASE_DEMO_ENV: baseline` to the CI job environment so `basectl check`
  passes without requiring an activated shell.
- Added `--manifest ./base_manifest.yaml` to `setup`, `check`, and `doctor`
  commands so they work without workspace configuration on CI runners.
- Added CI coverage for the representative service, environment,
  infrastructure, language fixture, UI, and dry-run startup contracts.

### Initial baseline (2026-06-12)

- Initialized the repository with the Base-managed repo baseline.
- Added a Base manifest, Brewfile, activation source, example command, and
  baseline validation script.
- Added the interactive `basectl demo base-demo` walkthrough and BATS coverage.
- Expanded GitHub Actions validation for the demo script and Base-backed demo
  flow.

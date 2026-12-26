# Frontend lockfile generation

The supported demo-console consumer remains **Node 22.22.0 with npm 10.9.4**,
as declared in `.mise.toml` and `services/demo-console/package.json`. Routine
setup, `npm ci`, audits, tests, builds and CI use that consumer. Lockfile
**generation** uses exact **npm 11.6.0** temporarily; it does not change the
project's npm pin or require a global npm upgrade.

This is the selected two-toolchain procedure in
[#380](https://github.com/basefoundry/base-demo/issues/380#issuecomment-8086556767),
retaining the generator already used for #379. npm 10's optional-peer resolver
cannot re-resolve the updated graph reliably. `lockfileVersion: 3` identifies
the file format, not which npm release generated it: both npm 10 and npm 11 can
write that format.

## Generate, then consume

Start in an isolated copy or issue worktree, review the intended dependency
change, and provision the declared tools with Base/mise. From the repository
root, enter a shell with `mise exec -- bash`, then run:

```bash
cd services/demo-console &&
# These must succeed before touching the lockfile.
test "$(node --version)" = v22.22.0 &&
test "$(npm --version)" = 10.9.4 &&

# npm exec uses a temporary/cached generator, not the project consumer.
test "$(npm exec --yes --package=npm@11.6.0 -- npm --version)" = 11.6.0 &&
npm exec --yes --package=npm@11.6.0 -- npm install --package-lock-only --ignore-scripts &&

# Return to the unchanged supported consumer and verify the generated graph.
test "$(npm --version)" = 10.9.4 &&
npm ci &&
npm audit --audit-level=moderate &&
npm audit --omit=dev --audit-level=moderate &&
npm test &&
npm run build
```

Run the commands sequentially and stop on any failure. The generation step
requires registry/cache access to the exact npm 11.6.0 package. `--ignore-scripts`
limits lockfile-only generation; it is not a replacement for the normal locked
install, audit, tests and production build. Do not use `--force`,
`--legacy-peer-deps`, an audit suppression, or a moving npm version.

Inspect `git diff -- package.json package-lock.json` and justify every intended
package/version change in the owning dependency issue. This procedure does not
authorize incidental upgrades. For a no-change rehearsal, copy the existing
package and lock into a scratch fixture, compare the resolved package versions
before/after, and leave the repository's tracked package files unchanged.
Record actual Node/npm versions and command results, including both audits.

Before merging an actual dependency refresh, return to the repository root and
run `bats tests/demo_console_test.bats`, `mise run validate`, `git diff --check`
and required hosted checks. Keep `.mise.toml`, the npm `packageManager` pin,
frontend setup guidance, [the frontend contract](contracts.md#contract-registry)
and CI consistent. A later decision to change the supported consumer is a
separate coordinated toolchain change.

# base-demo Release Policy

`base-demo` publishes versioned releases using Semantic Versioning. The first
formal release is `0.1.0`; the repository's `VERSION` file is the authoritative
identity, and duplicated metadata is checked against it.

`base-demo` releases are independent of Base, `base-cli`, and
`base-bash-libs` releases. The shared provider, platform, license, and
release-artifact rules are summarized in the [Base ecosystem platform, license,
and release policy](https://github.com/basefoundry/base/blob/main/docs/ecosystem-policy.md).

## Governed identity

The following values must agree with `VERSION`:

- `pyproject.toml` and the matching `uv.lock` project entry;
- `services/demo-console/package.json` and its lockfile root entry;
- the Base-style top-of-page tests, platform, and version badges plus the
  current-release and release-policy links in `README.md`; and
- the dated version heading in `CHANGELOG.md`.

`base-cli` and `base-bash-libs` versions are independent compatibility pins.
They do not change merely because base-demo publishes a release.

`.release/release-bom.json` is the coordinated release record. It captures the
exact Base, base-cli, base-bash-libs, and base-demo commits, contract identities,
supported platforms, required/advisory status, and compatibility result.
Moving development sources are advisory and do not block a release. In a release
PR, this tracked file is the prepared input: its base-demo self-commit values
cannot identify the eventual merge commit because editing them would change
that commit. The tag workflow finalizes both self-commit values from the
annotated tag target into an external BOM asset; it does not rewrite the reviewed
source tree or retag a release.

## Bootstrap provenance

`bin/base-demo-release-bom-check` is a strict publication check, not an input
preparation check. It runs Base's governed validator plus the demo policy in
`lib/release_contract/`. It requires all four immutable participants, supported
dependency-input identity, coherent platforms, and passing required combinations
for **both the macos-14 support platform (executed on macos-15) and
ubuntu-24.04**. Duplicate rows/participants, scalar type
errors, unknown source modes, stale pins, and any failed required row fail closed.

Evidence must name a concrete
`https://github.com/basefoundry/base-demo/actions/runs/<id>` run. The checker uses
authenticated, read-only `gh api` calls to verify the repository, exact release
commit, trusted `tests.yml` push/manual workflow, completed successful result,
unique passing platform job on its exact runner label, and passing
`validate-base-cli-source` job. It also retrieves the supported-input JSON at
that exact commit and compares it with the release input. Component evidence
must point to a verified combination run. A syntactically valid URL alone is
not proof; unavailable or mismatched GitHub evidence blocks publication. For
the logical macos-14 platform, the verifier accepts the historical macos-14
label and the current macos-15 label; new hosted validation uses macos-15.

The trust root is the reviewed workflow at the reviewed commit: CI must consume
the structured pins and assert resolved inputs. This verifies repository-owned
compatibility evidence, not a third-party or cryptographic build attestation.
macOS proves the full demo; Ubuntu retains its documented setup/read-only scope.

The historical checked-in v0.1.0 BOM is not fresh compatibility evidence and is
intentionally rejected. Do not rewrite published history or mark new rows passed
just to satisfy this gate. #293 supplies coherent supported inputs and #303
binds actual final-candidate evidence. Tests use isolated synthetic records and
mock server responses; those fixtures are never release proof.

The default inputs are `.release/release-bom.json` and
`.release/supported-dependencies.json`. Artifact inspection can use
`BASE_DEMO_RELEASE_BOM_PATH` and `BASE_DEMO_RELEASE_INPUTS_PATH`;
`BASE_DEMO_RELEASE_BOM_EXPECTED_COMMIT` binds the result to the reviewed target.
There is no offline bypass for publication. GitHub Actions grants only read
access to Actions evidence during verification.

### Installer inputs

Current-source release mode prepares the exact `base-bash-libs` selection from
`.release/supported-dependencies.json` before Base installation/setup. Its default
checkout is `$WORKSPACE_DIR/base-bash-libs`; an existing checkout must be clean at
the selected full commit, and the expected `lib/bash/std/lib_std.sh` must exist.
The installer exports that verified `lib/bash` path to every Base invocation.
`BASE_BASH_LIBS_CHECKOUT_DIR` can locate the checkout elsewhere; the library
repository/ref/commit overrides are explicit inputs and do not relax identity
verification. Developer mode preserves existing peer checkouts and an explicit
`BASE_BASH_LIBS_DIR`; it never clones or switches a library peer implicitly.

The published v0.2.1 installer predates this fix and retains #323. For that
historical artifact, prepare its BOM-pinned library 2.2.2 at
`1333c0e7e4c3004663cda635e04965cb9d76511d` next to Base before running it; never
reset or switch an existing contributor checkout to do so. The public-asset
smoke test retains its original cases and explicitly skips only the new
library-bootstrap cases for that exact old asset. A later public installer must
run all those cases, and its real clean-machine install remains a release gate.
Do not report the old asset as fixed by a source change.

The current source `install.sh` release path is pinned to reviewed immutable
inputs. These guarantees do **not** apply to the historical v0.1.0 installer.
The README downloads the checksum-verified `v0.2.1` release asset. It installs
Base v1.10.0 and base-demo v0.2.1 at the exact commits recorded in the public
release BOM. The asset is finalized from the annotated tag target, so its
self-commit pin is the exact immutable v0.2.1 commit.

The consumed inputs are:

- Base installer: the version, full commit and SHA-256 selected by
  `.release/supported-dependencies.json`, materialized in current `install.sh`;
- base-demo checkout: release ref `v0.2.1` and commit
  `784c8c975fe4954b5274219cb0a86ffec821e029`.

When preparing a release, update `PROJECT_RELEASE_REF` in the reviewed
`install.sh` source to the new release tag. Keep `PROJECT_RELEASE_COMMIT` as a
valid full commit pin; the tag workflow replaces it in the external installer
asset with the reviewed tag target. Do not try to embed the future merge SHA in
the commit that must have that identity. Update the Base release ref, commit,
installer URL, and checksum together whenever the supported Base release
changes. Verify the Base installer content with:

```bash
curl -fsSL https://raw.githubusercontent.com/basefoundry/base/<base-ref>/install.sh \
  | shasum -a 256
```

Release mode never pulls, resets, detaches, or switches an existing checkout.
If `~/work/base` or `~/work/base-demo` is a contributor checkout at another
revision, the command stops without changing it. Contributors should opt into
the local workspace explicitly:

```bash
./install.sh --dev
BASE_DEMO_DEV_MODE=1 ./install.sh
```

Developer mode reuses existing sibling checkouts exactly as they are, without
automatic pulls or branch changes. A developer may set `BASE_INSTALL_URL`,
`PROJECT_REPO_URL`, or related pin variables for an explicit local override;
missing checksum verification is warned about in this mode and is never
silently accepted by the release path.

## Release procedure

For the current train, use the [v0.2.1 owner handoff](v0.2.1-readiness.md).
Implementation/merge authority does not grant tag/publication authority or
waive the minor-release bake and independent-review decision.

1. Keep post-release work under `## [Unreleased]` in `CHANGELOG.md`.
2. In the v0.2.1 release PR, update `VERSION` and all
   governed metadata, promote `Unreleased` into a dated version section, and
   update the README badge strip, release links, and bootstrap pins in
   `install.sh`.
3. Generate or update the demo component row with
   `bin/base-demo-release-bom-row`, update `.release/release-bom.json` from the
   coordinated release inputs, then run `bin/base-demo-release-check`,
   `bin/base-demo-dependencies --check`, `mise run validate`, and the normal
   hosted pull-request checks. The prepared `not_tested` BOM is not publication
   proof and must fail the strict BOM gate. After merge, bind a successful
   exact-commit compatibility run with `base-demo-release-finalize --evidence-run`
   and check the resulting external BOM as shown in the owner handoff. Do not
   try to pin the final merge SHA in this commit.
4. After the release PR is merged to `main`, create an annotated tag from the
   clean merge commit: `git tag -a vX.Y.Z -m "base-demo vX.Y.Z"`.
5. Push the tag. The read-only `verify` job in the `Release Demo` workflow
   requires an annotated tag and verifies its reviewed ancestry, then generates
   an external BOM and installer pinned to the exact tag target. It checks both
   files and their SHA-256 manifests and uploads that verified artifact for the
   separate `release` job. The write-enabled job downloads and rechecks the same
   artifact before `bin/base-demo-release-publish` creates an explicit mutable
   draft through REST and retains its numeric ID, then uploads
   `release-bom.json`, `release-bom.sha256`, `install.sh`, and
   `install.sh.sha256`. The helper independently downloads all four uploaded
   assets, compares their bytes and checksum sidecars with the verified local
   inputs, and rechecks draft/asset identity plus the remote annotated tag's
   exact target. Only then does it publish that same numeric release ID. The
   publication response must retain those assets and report a stable immutable
   release; a failed response check is not a successful publication verdict.
6. Treat published tags and releases as immutable. Corrections require a new
   patch release; do not retag a published version or replace its release
   assets.

### Uploaded-draft gate and failure handling

The publisher uses the release job's existing `GITHUB_TOKEN` with
`contents: write` and `actions: read`. Numeric draft/asset lookup, upload/readback and publication do
not require a new PAT, repository setting, permission, or protection bypass.
The earlier identity, annotated provenance, exact-commit compatibility and
strict finalized-BOM checks remain prerequisites; the internal publication
helper is not a standalone shortcut around them. The applicable release
acceptance and minor bake must already be recorded by the release owner.

`gh release create` with files but without `--draft` internally creates a
draft, uploads, and publishes before returning. That implicit sequence provides
no independent uploaded-byte inspection boundary. This workflow explicitly
creates a REST draft and retains its numeric ID, verifies exactly the canonical asset names, uploaded state,
sizes and identities, performs authenticated byte readback, and publishes only
after those checks pass. A missing/extra/corrupt asset, download failure,
premature published state or moved tag blocks the publication call. Replaced
release/asset IDs or changed asset metadata during readback also fail closed.

Failures before the final publish request leave the draft for attended
inspection; the helper never deletes, replaces, retags or retries a release.
A failure reading the publish response may mean publication already occurred:
inspect the live state before doing anything else. Do not rerun creation or
upload blindly, and never overwrite published assets. Authenticated read-only
inspection can use `gh api repos/basefoundry/base-demo/releases/<release-id>`
and `gh api repos/basefoundry/base-demo/releases/assets/<asset-id> -H
"Accept: application/octet-stream"` redirected to a new local file. The REST
release-by-tag endpoint describes published releases, so draft operations use
the retained numeric release and asset IDs; no GraphQL lookup is required.
Resolve the owning issue and repeat the applicable source/compatibility and
artifact verification before any separately authorized retry or completion.

The immediate immutable response check does not replace final public tag,
release, four-asset/checksum and clean-installer readback. Those remain owned by
the release issue. For v0.3.0, use #387 and the bounded no-issue/PR-review-loop
exception recorded in #383. The maintainer also explicitly waived elapsed
bake for this stabilization release and limited failed GitHub check retries to
two, followed by an authorized bounded bypass recorded with the real check
state. Queued checks are not failures; no cancellation, invented pass, rules
change or known-defect concealment is authorized. Candidate identity, actual
source/installer/BOM/artifact evidence and public readback remain required.

The provenance helper can be dry-run against a local fixture with
`bin/base-demo-release-provenance --repo PATH --main-ref REF vX.Y.Z COMMIT`.
The workflow does not publish from ordinary branch or pull-request events. A
release is therefore reproducible from a reviewed merge commit and an explicit
annotated tag push.

## SemVer journey

Before `1.0.0`, patch releases contain fixes and documentation while minor
releases add meaningful demo contracts or capabilities. SemVer technically
allows breaking changes in `0.x`, but base-demo requires an explicit migration
note for any contract change and avoids silent breaks.

`1.0.0` is appropriate once the operator journey, CLI/demo output contracts,
service and environment schemas, supported-platform boundaries, release
automation, provenance, and upgrade guidance are stable and documented.

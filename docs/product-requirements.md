# base-demo Product Requirements

Base product-intent reference: [Base PRD at `878f3a4f`](https://github.com/basefoundry/base/blob/878f3a4f074e80ef06d60e4e579966749a1e5373/docs/product-requirements.md).
Acceptance of this document against that commit is tracked on
[#376](https://github.com/basefoundry/base-demo/issues/376).

## The problem

A reference project loses value when its setup instructions, manifest, commands
and evidence describe different projects. Evaluators need a small example they
can inspect; adopters need a credible project shape; maintainers need a fixture
that exposes integration drift.

`base-demo` serves as Base's reference workspace and integration fixture. It
combines small services, project commands and disposable scenarios so selected
contracts can be inspected and exercised together. [Base's product thesis](https://github.com/basefoundry/base/blob/878f3a4f074e80ef06d60e4e579966749a1e5373/docs/product-requirements.md#product-thesis)
provides the upstream product context. The [capability matrix](base-capability-matrix.md)
records exactly which capabilities this demo demonstrates, omits or awaits.

## Who it is for and not for

It is for developers evaluating the documented first-success paths, maintainers
adopting a project manifest, and base-demo contributors validating issue-backed
changes against the supported inputs. The [three entry journeys](first-success.md)
provide prerequisites, completion checks and recovery guidance for those tasks.

It is not a production application, a deployment platform, or certification of
every upstream contract. People seeking deep business logic, cloud deployment,
Kubernetes, or operational staging and production environments need a different
project. The [representative environment](representative-environment.md) defines
how small and shallow this fixture remains.

## Principles

- **Keep project responsibilities visible.** The manifest, service code,
  fixtures and project-specific validation live here. Evaluate their boundary
  against [Base's project contract](https://github.com/basefoundry/base/blob/878f3a4f074e80ef06d60e4e579966749a1e5373/docs/product-requirements.md#project-contract).
- **Keep examples inspectable.** Services stay small, and native build tools
  remain visible. Add complexity only when it demonstrates an agreed contract;
  the [representative environment](representative-environment.md) owns the design.
- **Teach consent through executable evidence.** The [trust scenarios](trust-scenarios.md)
  demonstrate denial, approval, invalidation and revocation in disposable
  fixtures. Their upstream intent reference is [Base's Trust job](https://github.com/basefoundry/base/blob/878f3a4f074e80ef06d60e4e579966749a1e5373/docs/product-requirements.md#core-jobs).
- **Bound every capability claim.** Keep the [capability matrix](base-capability-matrix.md),
  [contract registry](contracts.md) and executable checks aligned. A passing
  fixture proves its stated assertions and platform scope.
- **Distinguish current-source and released evidence.** Use the
  [supported inputs](../.release/supported-dependencies.json) for current-source
  guidance and the [release procedure](release.md) for immutable publication
  evidence. Preserve records of completed releases.
- **Make the next person's task possible from public sources.** Keep entry
  journeys, workspace examples, diagnostics and check results inspectable.
  [Base's handoff requirements](https://github.com/basefoundry/base/blob/878f3a4f074e80ef06d60e4e579966749a1e5373/docs/product-requirements.md#handoff)
  define the upstream intent; the [workspace scenarios](workspace-scenarios.md)
  state this fixture's actual coverage.

## Non-goals

- base-demo's own area redesign and full documentation reorganization,
  deferred to Stage 4 by [Base's plan, Step 6](https://github.com/basefoundry/base/blob/878f3a4f074e80ef06d60e4e579966749a1e5373/docs/governance/IMPLEMENTATION-PLAN.md#step-6-bring-base-demo-into-lockstep).
  [#372](https://github.com/basefoundry/base-demo/issues/372) is this
  repository's Stage 4 adoption issue.
- New demo behavior proposed through this document, or an exhaustive copy of
  upstream capabilities and tests.
- Owning upstream runtime or orchestration implementation; responsibility
  boundaries follow [Base's project contract](https://github.com/basefoundry/base/blob/878f3a4f074e80ef06d60e4e579966749a1e5373/docs/product-requirements.md#project-contract).
- A production service architecture, deployment credentials, or operational
  staging and production targets. Those environment files are modeled examples.
- Claiming platform support beyond the demo's current
  [platform boundary](../README.md#platform-requirements). Native Windows is
  blocked upstream in the [capability matrix's native Windows row](base-capability-matrix.md#capability-matrix);
  [#302](https://github.com/basefoundry/base-demo/issues/302) tracks its bounded
  consumer example. Base's pinned PRD records the upstream
  [platform scope](https://github.com/basefoundry/base/blob/878f3a4f074e80ef06d60e4e579966749a1e5373/docs/product-requirements.md#platform-scope)
  at that commit.
- Treating reference-only tools, optional infrastructure or future upstream
  contracts as baseline requirements. The [tooling test bed](tooling-testbed.md)
  and capability matrix record those distinctions.

## Major capabilities

1. **Entry journeys:** evaluator, adopter and contributor paths with observable
   completion and safe recovery in [first success](first-success.md).
2. **Project integration:** manifest-declared setup, activation, health,
   commands and build/test delegation, described in the
   [contract registry](contracts.md) and [command reference](../README.md#complete-command-reference).
3. **Representative environment:** small Go, Python, Java, C and C++ fixtures,
   a React/Vite console, optional Compose infrastructure, and catalog-driven
   service inspection and lifecycle. Only `dev` is operational;
   [the environment design](representative-environment.md#environment-model)
   defines the modeled `staging` and `prod` configurations.
4. **Project walkthrough:** the [manifest](../base_manifest.yaml) declares
   `demo.script` for the [walkthrough](representative-environment.md#main-demo-shape),
   which exercises project and workspace commands and supports non-interactive
   validation.
5. **Workspace and trust fixtures:** peer-repository onboarding and handoff
   examples, selected workspace validation/recovery scenarios, and isolated
   trust/consent scenarios. The [workspace](workspace-scenarios.md) and
   [trust](trust-scenarios.md) guides identify exact inputs and assertion limits.
6. **Tooling coexistence test bed:** the [tooling matrix](tooling-testbed.md#adapter-matrix)
   distinguishes active baseline tools, optional task-runner wrappers, read-only
   generated-environment reports and inactive reference examples.
7. **Validation and release evidence:** a repository validator, focused tests,
   hosted platform lanes, supported dependency inputs and governed release
   artifacts. The [capability matrix](base-capability-matrix.md) and
   [release policy](release.md) distinguish scenario results from final release
   compatibility evidence.

These describe the current project without defining an Area vocabulary or
claiming new platform or command support.

## How success is measured

- Each [entry journey](first-success.md) has a reproducible completion check,
  prerequisites and a safe failure/recovery path.
- The repository validator and relevant focused tests pass for a changed
  candidate; hosted evidence covers the claimed platform and dependency inputs.
  The [contributor guide](../CONTRIBUTING.md) and [capability matrix](base-capability-matrix.md)
  provide the existing checks and evidence boundaries.
- Every demonstrated capability has an executable evidence pointer, and omitted
  or blocked capabilities remain explicitly identified in the matrix.
- The [contract registry](contracts.md) agrees with the manifest, scripts,
  walkthrough and CI; a changed binding promise has a corresponding check.
- A published release has the exact-commit compatibility and immutable artifact
  evidence required by the [release procedure](release.md#release-procedure).
- Another contributor can inspect and validate the fixture from its documented
  inputs and public instructions. Internal scenario success remains evidence
  for this fixture, without implying independent external adoption.

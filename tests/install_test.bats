#!/usr/bin/env bats

setup() {
  TEST_ROOT="$(cd "$BATS_TEST_DIRNAME/.." && pwd -P)"
  TEST_TMPDIR="$(mktemp -d "${TMPDIR:-/tmp}/base-demo-install-test.XXXXXX")"
  TEST_BOOTSTRAP="${BASE_DEMO_TEST_BOOTSTRAP:-$TEST_ROOT/install.sh}"
  TEST_FAKE_BIN="$TEST_TMPDIR/bin"
  TEST_INSTALLER="$TEST_TMPDIR/base-install.sh"
  TEST_MARKER="$TEST_TMPDIR/installer-executed"
  TEST_GIT_LOG="$TEST_TMPDIR/git.log"
  TEST_BASE_COMMIT="$(sed -n 's/^BASE_RELEASE_COMMIT="${BASE_RELEASE_COMMIT:-\([^}]*\)}"$/\1/p' "$TEST_BOOTSTRAP")"
  TEST_PROJECT_COMMIT="$(sed -n 's/^PROJECT_RELEASE_COMMIT="${PROJECT_RELEASE_COMMIT:-\([^}]*\)}"$/\1/p' "$TEST_BOOTSTRAP")"
  TEST_PROJECT_REF="$(sed -n 's/^PROJECT_RELEASE_REF="${PROJECT_RELEASE_REF:-\([^}]*\)}"$/\1/p' "$TEST_BOOTSTRAP")"
  TEST_BASE_REF="$(sed -n 's/^BASE_RELEASE_REF="${BASE_RELEASE_REF:-\([^}]*\)}"$/\1/p' "$TEST_BOOTSTRAP")"
  TEST_BASH_LIBS_COMMIT="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["components"]["base-bash-libs"]["commit"])' "$TEST_ROOT/.release/supported-dependencies.json")"
  TEST_BASH_LIBS_REF="v$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["components"]["base-bash-libs"]["version"])' "$TEST_ROOT/.release/supported-dependencies.json")"

  export BASE_DEMO_TEST_BASH_LIBS_COMMIT="$TEST_BASH_LIBS_COMMIT"
  mkdir -p "$TEST_FAKE_BIN"
  write_fake_curl
  write_fake_git
  write_test_installer
}

teardown() {
  rm -rf "$TEST_TMPDIR"
}

write_fake_curl() {
  cat > "$TEST_FAKE_BIN/curl" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

output=""
while (($#)); do
  case "$1" in
    -o)
      output="$2"
      shift 2
      ;;
    -*)
      shift
      ;;
    *)
      shift
      ;;
  esac
done

if [[ -z "$output" ]]; then
  printf 'fake curl expected -o <path>\n' >&2
  exit 1
fi

cp "${BASE_DEMO_TEST_INSTALLER:?}" "$output"
EOF
  chmod +x "$TEST_FAKE_BIN/curl"
}

write_fake_git() {
  cat > "$TEST_FAKE_BIN/git" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

printf '%s\n' "$*" >> "${BASE_DEMO_TEST_GIT_LOG:?}"

if [[ "${1:-}" == "-C" ]]; then
  checkout_dir="${2:?}"
  operation="${3:-}"
  if [[ "$operation" == "status" || ("$operation" == "rev-parse" && "${4:-}" == "HEAD") ]]; then
    case "$checkout_dir" in
      */base-bash-libs)
        if [[ "$operation" == "status" ]]; then
          printf '%s\n' "${BASE_DEMO_TEST_BASH_LIBS_STATUS:-}"
        else
          printf '%s\n' "${BASE_DEMO_TEST_BASH_LIBS_COMMIT:?}"
        fi
        ;;
      */base)
        if [[ "$operation" == "status" ]]; then
          printf '%s\n' "${BASE_DEMO_TEST_BASE_STATUS:-}"
        else
          printf '%s\n' "${BASE_DEMO_TEST_BASE_COMMIT:?}"
        fi
        ;;
      *)
        if [[ "$operation" == "status" ]]; then
          printf '%s\n' "${BASE_DEMO_TEST_PROJECT_STATUS:-}"
        else
          printf '%s\n' "${BASE_DEMO_TEST_PROJECT_COMMIT:?}"
        fi
      ;;
    esac
  fi
  exit 0
fi

if [[ "${1:-}" == "clone" ]]; then
  project_dir=""
  for argument in "$@"; do
    project_dir="$argument"
  done
  mkdir -p "$project_dir/.git"
  if [[ "$project_dir" == */base-bash-libs ]]; then
    mkdir -p "$project_dir/lib/bash/std"
    printf '# library fixture\n' > "$project_dir/lib/bash/std/lib_std.sh"
  else
    printf 'name: base-demo\n' > "$project_dir/base_manifest.yaml"
  fi
  exit 0
fi

printf 'unexpected fake git args: %s\n' "$*" >&2
exit 1
EOF
  chmod +x "$TEST_FAKE_BIN/git"
}

write_test_installer() {
  cat > "$TEST_INSTALLER" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

base_dir=""
while (($#)); do
  case "$1" in
    --dir)
      base_dir="$2"
      shift 2
      ;;
    --no-profile)
      shift
      ;;
    *)
      shift
      ;;
  esac
done

mkdir -p "$base_dir/.git" "$base_dir/bin"
cat > "$base_dir/bin/basectl" <<'BASECTL'
#!/usr/bin/env bash
if [[ "${BASE_DEMO_TEST_REQUIRE_BASH_LIBS:-0}" == 1 && ! -f "${BASE_BASH_LIBS_DIR:-}/std/lib_std.sh" ]]; then
  printf 'ERROR: Base reusable Bash libraries were not found before setup.\n' >&2
  exit 1
fi
printf 'basectl %s\n' "$*"
BASECTL
chmod +x "$base_dir/bin/basectl"
printf 'executed\n' > "${BASE_DEMO_TEST_MARKER:?}"
if [[ "${BASE_DEMO_TEST_REQUIRE_BASH_LIBS:-0}" == 1 ]]; then
  "$base_dir/bin/basectl" setup
fi
EOF
  chmod +x "$TEST_INSTALLER"
}

run_installer() {
  local checksum="${1:-}"
  shift || true
  env -u BASE_BASH_LIBS_DIR \
    PATH="$TEST_FAKE_BIN:$PATH" \
    BASE_DEMO_TEST_INSTALLER="$TEST_INSTALLER" \
    BASE_DEMO_TEST_MARKER="$TEST_MARKER" \
    BASE_DEMO_TEST_GIT_LOG="$TEST_GIT_LOG" \
    BASE_DEMO_TEST_BASE_COMMIT="$TEST_BASE_COMMIT" \
    BASE_DEMO_TEST_BASH_LIBS_COMMIT="${TEST_BASH_LIBS_ACTUAL_COMMIT:-$TEST_BASH_LIBS_COMMIT}" \
    BASE_DEMO_TEST_PROJECT_COMMIT="$TEST_PROJECT_COMMIT" \
    BASE_BASH_LIBS_RELEASE_REF="$TEST_BASH_LIBS_REF" \
    BASE_BASH_LIBS_RELEASE_COMMIT="$TEST_BASH_LIBS_COMMIT" \
    WORKSPACE_DIR="$TEST_TMPDIR/work" \
    BASE_INSTALL_URL="https://example.invalid/base-install.sh" \
    BASE_INSTALL_SHA256="$checksum" \
    BASE_RELEASE_COMMIT="$TEST_BASE_COMMIT" \
    PROJECT_RELEASE_COMMIT="$TEST_PROJECT_COMMIT" \
    RUN_UPDATE_PROFILE=false \
    "$TEST_BOOTSTRAP" "$@"
}

installer_sha256() {
  shasum -a 256 "$TEST_INSTALLER" | awk '{print $1}'
}

@test "install.sh aborts before executing installer when checksum mismatches" {
  run run_installer "0000000000000000000000000000000000000000000000000000000000000000"

  [ "$status" -ne 0 ]
  [[ "$output" == *"checksum mismatch"* ]]
  [ ! -f "$TEST_MARKER" ]
}

@test "install.sh aborts in release mode when checksum is not configured" {
  run run_installer ""

  [ "$status" -ne 0 ]
  [[ "$output" == *"checksum is required in release mode"* ]]
  [ ! -f "$TEST_MARKER" ]
}

@test "install.sh verifies matching checksum before executing installer" {
  run run_installer "$(installer_sha256)"

  [ "$status" -eq 0 ]
  [[ "$output" == *"Verified Base installer SHA-256"* ]]
  [[ "$output" != *"checksum verification skipped"* ]]
  [ -f "$TEST_MARKER" ]
}

@test "install.sh pins the Base and project revisions on a fresh release install" {
  run run_installer "$(installer_sha256)"

  [ "$status" -eq 0 ]
  [[ "$output" == *"Installing pinned Base release '$TEST_BASE_REF'"* ]]
  [[ "$output" == *"Cloning pinned base-demo release '$TEST_PROJECT_REF'"* ]]
  [[ "$output" == *"Verified pinned Base commit $TEST_BASE_COMMIT"* ]]
  [[ "$output" == *"Verified pinned base-demo commit $TEST_PROJECT_COMMIT"* ]]
  grep -Fq -- "clone --depth 1 --branch $TEST_PROJECT_REF https://github.com/basefoundry/base-demo.git" "$TEST_GIT_LOG"
  [ -f "$TEST_MARKER" ]
}

@test "install.sh reuses matching existing checkouts without fetching or switching" {
  write_existing_bash_libs
  mkdir -p "$TEST_TMPDIR/work/base/.git" "$TEST_TMPDIR/work/base/bin" "$TEST_TMPDIR/work/base-demo/.git"
  printf 'name: base-demo\n' > "$TEST_TMPDIR/work/base-demo/base_manifest.yaml"
  printf '#!/usr/bin/env bash\nprintf "basectl fixture\\n"\n' > "$TEST_TMPDIR/work/base/bin/basectl"
  chmod +x "$TEST_TMPDIR/work/base/bin/basectl"
  run run_installer "$(installer_sha256)"
  [ "$status" -eq 0 ]
  [ ! -f "$TEST_MARKER" ]
  ! grep -Eq '(^| )(pull|clone|fetch|checkout|switch|reset)( |$)' "$TEST_GIT_LOG"
}

@test "install.sh refuses to move an existing checkout that is not at the release pin" {
  mkdir -p "$TEST_TMPDIR/work/base/.git" "$TEST_TMPDIR/work/base-demo/.git"
  printf '%s\n' "unexpected" > "$TEST_TMPDIR/work/base/.git/placeholder"
  run env \
    PATH="$TEST_FAKE_BIN:$PATH" \
    BASE_DEMO_TEST_INSTALLER="$TEST_INSTALLER" \
    BASE_DEMO_TEST_MARKER="$TEST_MARKER" \
    BASE_DEMO_TEST_GIT_LOG="$TEST_GIT_LOG" \
    BASE_DEMO_TEST_BASE_COMMIT="unexpected-base" \
    BASE_DEMO_TEST_PROJECT_COMMIT="$TEST_PROJECT_COMMIT" \
    WORKSPACE_DIR="$TEST_TMPDIR/work" \
    BASE_INSTALL_URL="https://example.invalid/base-install.sh" \
    BASE_INSTALL_SHA256="$(installer_sha256)" \
    BASE_RELEASE_COMMIT="$TEST_BASE_COMMIT" \
    PROJECT_RELEASE_COMMIT="$TEST_PROJECT_COMMIT" \
    RUN_UPDATE_PROFILE=false \
    "$TEST_BOOTSTRAP"

  [ "$status" -ne 0 ]
  [[ "$output" == *"expected pinned release commit '$TEST_BASE_COMMIT'"* ]]
  run grep -Fq -- "pull" "$TEST_GIT_LOG"
  [ "$status" -ne 0 ]
  [ ! -f "$TEST_MARKER" ]
}

@test "install.sh refuses to use a dirty existing checkout in release mode" {
  mkdir -p "$TEST_TMPDIR/work/base/.git" "$TEST_TMPDIR/work/base-demo/.git"
  run env \
    PATH="$TEST_FAKE_BIN:$PATH" \
    BASE_DEMO_TEST_INSTALLER="$TEST_INSTALLER" \
    BASE_DEMO_TEST_MARKER="$TEST_MARKER" \
    BASE_DEMO_TEST_GIT_LOG="$TEST_GIT_LOG" \
    BASE_DEMO_TEST_BASE_COMMIT="$TEST_BASE_COMMIT" \
    BASE_DEMO_TEST_BASE_STATUS=" M install.sh" \
    BASE_DEMO_TEST_PROJECT_COMMIT="$TEST_PROJECT_COMMIT" \
    WORKSPACE_DIR="$TEST_TMPDIR/work" \
    BASE_INSTALL_URL="https://example.invalid/base-install.sh" \
    BASE_INSTALL_SHA256="$(installer_sha256)" \
    BASE_RELEASE_COMMIT="$TEST_BASE_COMMIT" \
    PROJECT_RELEASE_COMMIT="$TEST_PROJECT_COMMIT" \
    RUN_UPDATE_PROFILE=false \
    "$TEST_BOOTSTRAP"

  [ "$status" -ne 0 ]
  [[ "$output" == *"has local changes"* ]]
  [ ! -f "$TEST_MARKER" ]
}

@test "install.sh --dev reuses sibling checkouts without pulling or switching revisions" {
  mkdir -p "$TEST_TMPDIR/work/base/.git" "$TEST_TMPDIR/work/base-demo/.git" "$TEST_TMPDIR/work/base/bin"
  cat > "$TEST_TMPDIR/work/base/bin/basectl" <<'EOF'
#!/usr/bin/env bash
printf 'basectl %s\n' "$*"
EOF
  chmod +x "$TEST_TMPDIR/work/base/bin/basectl"
  printf 'name: base-demo\n' > "$TEST_TMPDIR/work/base-demo/base_manifest.yaml"

  run env \
    PATH="$TEST_FAKE_BIN:$PATH" \
    BASE_DEMO_TEST_INSTALLER="$TEST_INSTALLER" \
    BASE_DEMO_TEST_MARKER="$TEST_MARKER" \
    BASE_DEMO_TEST_GIT_LOG="$TEST_GIT_LOG" \
    BASE_DEMO_TEST_BASE_COMMIT="feature-base" \
    BASE_DEMO_TEST_PROJECT_COMMIT="feature-demo" \
    WORKSPACE_DIR="$TEST_TMPDIR/work" \
    BASE_INSTALL_SHA256="" \
    RUN_UPDATE_PROFILE=false \
    "$TEST_BOOTSTRAP" --dev

  [ "$status" -eq 0 ]
  [[ "$output" == *"Mode: developer"* ]]
  [[ "$output" == *"without pulling or switching revisions"* ]]
  run grep -Fq -- "pull" "$TEST_GIT_LOG"
  [ "$status" -ne 0 ]
  run grep -Fq -- "clone" "$TEST_GIT_LOG"
  [ "$status" -ne 0 ]
  [ ! -f "$TEST_MARKER" ]
}

@test "BASE_DEMO_DEV_MODE enables the same safe local-checkout behavior" {
  mkdir -p "$TEST_TMPDIR/work/base/.git" "$TEST_TMPDIR/work/base-demo/.git" "$TEST_TMPDIR/work/base/bin"
  cat > "$TEST_TMPDIR/work/base/bin/basectl" <<'EOF'
#!/usr/bin/env bash
printf 'basectl %s\n' "$*"
EOF
  chmod +x "$TEST_TMPDIR/work/base/bin/basectl"
  printf 'name: base-demo\n' > "$TEST_TMPDIR/work/base-demo/base_manifest.yaml"

  run env \
    PATH="$TEST_FAKE_BIN:$PATH" \
    BASE_DEMO_TEST_INSTALLER="$TEST_INSTALLER" \
    BASE_DEMO_TEST_MARKER="$TEST_MARKER" \
    BASE_DEMO_TEST_GIT_LOG="$TEST_GIT_LOG" \
    BASE_DEMO_TEST_BASE_COMMIT="feature-base" \
    BASE_DEMO_TEST_PROJECT_COMMIT="feature-demo" \
    WORKSPACE_DIR="$TEST_TMPDIR/work" \
    BASE_DEMO_DEV_MODE=1 \
    BASE_INSTALL_SHA256="" \
    RUN_UPDATE_PROFILE=false \
    "$TEST_BOOTSTRAP"

  [ "$status" -eq 0 ]
  [[ "$output" == *"Mode: developer"* ]]
  run grep -Fq -- "pull" "$TEST_GIT_LOG"
  [ "$status" -ne 0 ]
  run grep -Fq -- "clone" "$TEST_GIT_LOG"
  [ "$status" -ne 0 ]
}


require_current_bash_bootstrap() {
  if [[ "${BASE_DEMO_TEST_LEGACY_BASH_BOOTSTRAP:-0}" == 1 ]]; then
    skip "historical v0.2.1 installer retains known #323 missing-peer behavior"
  fi
}

write_existing_bash_libs() {
  mkdir -p "$TEST_TMPDIR/work/base-bash-libs/.git" "$TEST_TMPDIR/work/base-bash-libs/lib/bash/std"
  printf '# existing library fixture\n' > "$TEST_TMPDIR/work/base-bash-libs/lib/bash/std/lib_std.sh"
}

@test "install.sh bootstraps the exact Bash library before Base setup" {
  require_current_bash_bootstrap
  # Bats isolates each test; the export is only for its child installer fixture.
  # shellcheck disable=SC2030,SC2031
  export BASE_DEMO_TEST_REQUIRE_BASH_LIBS=1

  run run_installer "$(installer_sha256)"

  [ "$status" -eq 0 ]
  [[ "$output" == *"Verified pinned base-bash-libs commit $TEST_BASH_LIBS_COMMIT"*"Installing pinned Base release"* ]]
  [[ "$output" == *"basectl setup --manifest"* ]]
  grep -Fq -- "clone --depth 1 --branch $TEST_BASH_LIBS_REF https://github.com/basefoundry/base-bash-libs.git $TEST_TMPDIR/work/base-bash-libs" "$TEST_GIT_LOG"
  [ -f "$TEST_TMPDIR/work/base-demo/base_manifest.yaml" ]
}

@test "install.sh verifies and reuses an existing pinned Bash library" {
  require_current_bash_bootstrap
  write_existing_bash_libs
  # Bats isolates each test; the export is only for its child installer fixture.
  # shellcheck disable=SC2030,SC2031
  export BASE_DEMO_TEST_REQUIRE_BASH_LIBS=1

  run run_installer "$(installer_sha256)"

  [ "$status" -eq 0 ]
  [[ "$output" == *"Verified pinned base-bash-libs commit $TEST_BASH_LIBS_COMMIT"* ]]
  run grep -F -- "clone --depth 1 --branch $TEST_BASH_LIBS_REF" "$TEST_GIT_LOG"
  [ "$status" -eq 1 ]
}

@test "install.sh refuses a dirty Bash library before invoking Base" {
  require_current_bash_bootstrap
  write_existing_bash_libs
  # Bats isolates each test; the export is only for its child installer fixture.
  # shellcheck disable=SC2030,SC2031
  export BASE_DEMO_TEST_BASH_LIBS_STATUS=' M lib/bash/std/lib_std.sh'

  run run_installer "$(installer_sha256)"

  [ "$status" -eq 1 ]
  [[ "$output" == *"base-bash-libs checkout"*"has local changes"* ]]
  [ ! -f "$TEST_MARKER" ]
  run grep -E '(^| )(clone|pull|fetch|checkout|switch|reset)( |$)' "$TEST_GIT_LOG"
  [ "$status" -eq 1 ]
}

@test "install.sh refuses a divergent Bash library without switching it" {
  require_current_bash_bootstrap
  write_existing_bash_libs
  TEST_BASH_LIBS_ACTUAL_COMMIT=ffffffffffffffffffffffffffffffffffffffff

  run run_installer "$(installer_sha256)"

  [ "$status" -eq 1 ]
  [[ "$output" == *"base-bash-libs checkout at 'ffffffffffffffffffffffffffffffffffffffff'"*"expected pinned release commit '$TEST_BASH_LIBS_COMMIT'"* ]]
  [ ! -f "$TEST_MARKER" ]
  run grep -E '(^| )(clone|pull|fetch|checkout|switch|reset)( |$)' "$TEST_GIT_LOG"
  [ "$status" -eq 1 ]
}

@test "install.sh refuses a Bash library path that is not a checkout" {
  require_current_bash_bootstrap
  mkdir -p "$TEST_TMPDIR/work/base-bash-libs"

  run run_installer "$(installer_sha256)"

  [ "$status" -eq 1 ]
  [[ "$output" == *"base-bash-libs path"*"not a Git checkout"* ]]
  [ ! -f "$TEST_MARKER" ]
}

@test "install.sh developer mode does not switch or clone a Bash library peer" {
  require_current_bash_bootstrap
  write_existing_bash_libs
  # Bats isolates each test; the export is only for its child installer fixture.
  # shellcheck disable=SC2030,SC2031
  export BASE_DEMO_TEST_BASH_LIBS_STATUS=' M lib/bash/std/lib_std.sh'
  TEST_BASH_LIBS_ACTUAL_COMMIT=ffffffffffffffffffffffffffffffffffffffff

  run run_installer "$(installer_sha256)" --dev

  [ "$status" -eq 0 ]
  [[ "$output" == *"Developer mode: reusing base-bash-libs checkout"* ]]
  run grep -E '(^| )(clone|pull|fetch|checkout|switch|reset)( |$).*base-bash-libs' "$TEST_GIT_LOG"
  [ "$status" -eq 1 ]
}

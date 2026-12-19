#!/usr/bin/env bash
# Roleworks CI adapter snippet for a generic shell runner (Buildkite, Jenkins,
# Azure DevOps, CodeBuild, a cron job or a plain runner).
#
# Host-owned reference material: copy it into the host's CI configuration or
# repository and call it from the runner, e.g.
#   bash ci/verify.sh
# It is never run from the crew folder, and this repository ships no pipeline
# (docs/decisions/0016). Pair it with docs/branch-protection.md so a failing run
# actually blocks the merge.
#
# Assumes a Linux x86_64 agent with bash, git and curl or wget (Windows agents
# need Git Bash or WSL). Calls the crew's pinned scanner installer into a local
# tools folder, then runs the single gate in strict mode.
set -euo pipefail

TOOLS_DIR="${TOOLS_DIR:-$PWD/.ci-tools}"
crew_dir="$(sed -n 's/^crew_dir=//p' roster.conf 2>/dev/null || true)"
crew_dir="${crew_dir:-roleworks}"

bash "$crew_dir/scripts/install-scanners.sh" --dir "$TOOLS_DIR"
PATH="$TOOLS_DIR:$PATH"
export PATH

REQUIRE_TOOLING=1
REQUIRE_SCANNERS=1
export REQUIRE_TOOLING REQUIRE_SCANNERS

bash ./scripts/verify.sh

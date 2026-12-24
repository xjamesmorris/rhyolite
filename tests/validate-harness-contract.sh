#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd -P -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
PLUGIN_ROOT="${ROOT}/plugins/rhyolite"
HARNESS_COMMON="${PLUGIN_ROOT}/lib/harness/common.sh"
PREFERENCE_HELPER="${PLUGIN_ROOT}/scripts/launcher-preferences.sh"
RUNNER="${PLUGIN_ROOT}/skills/readonly-repository-review/scripts/run-parallel-reviews.sh"
PROMPT="${PLUGIN_ROOT}/skills/readonly-repository-review/review-prompt.txt"
REVIEW_SKILL="${PLUGIN_ROOT}/skills/readonly-repository-review/SKILL.md"
OUTPUT_HELPER="${PLUGIN_ROOT}/skills/readonly-repository-review/scripts/review-output.sh"
LAUNCHER="${PLUGIN_ROOT}/bin/rhyolite"
AGENT_ROOT="${PLUGIN_ROOT}/agents"
COPILOT_WORKER_AGENT="${AGENT_ROOT}/repo-review-worker.agent.md"
SKILL_ROOT="${PLUGIN_ROOT}/skills"
PLUGIN_MANIFEST="${PLUGIN_ROOT}/plugin.json"
MARKETPLACE_MANIFEST="${ROOT}/.github/plugin/marketplace.json"
NOOP_FIXTURE_ROOT="${ROOT}/tests/fixtures/harnesses"
NOOP_ADAPTER_FIXTURE="${NOOP_FIXTURE_ROOT}/noop.sh"
NOOP_WORKER_FIXTURE="${NOOP_FIXTURE_ROOT}/noop-worker.sh"
REPOSITORY_DISCOVERY_CURL_FIXTURE="${ROOT}/tests/fixtures/repository-discovery-curl.sh"

required_contract_functions=(
    harness_id
    harness_display_name
    harness_cli_name
    harness_require_cli
    harness_capability
    harness_default_model
    harness_list_models
    harness_validate_model_id
    harness_model_choices
    harness_max_reasoning_effort
    harness_reasoning_effort_choices
    harness_validate_reasoning_effort
    harness_default_context_tier
    harness_context_choices
    harness_validate_context_tier
    harness_auth_secret_env_vars
    harness_login_remediation
    harness_provider_summary
    harness_resume_policy
    harness_prepare_run
    harness_prepare_worker_home
    harness_snapshot_transport
    harness_configure_snapshot_transport
    harness_worker_argv
    harness_worker_env
    harness_report_repair_argv
    harness_report_repair_env
    harness_write_research_mcp_config
    harness_research_worker_argv
    harness_research_worker_env
    harness_finalize_research_session
    harness_normalize_worker_output
    harness_detect_worker_violation
    harness_worker_outcome
    harness_worker_continuation_argv
    harness_render_request
    harness_extract_final_report
    harness_extract_report_repair
    harness_verify_isolation
    harness_persist_agent_state
    harness_sanitize_runtime_home
    harness_allow_all_detected
)

fail() {
    printf 'ERROR: %s\n' "$1" >&2
    exit 1
}

assert_equal() {
    local expected="$1"
    local actual="$2"
    local label="$3"

    [[ "${actual}" == "${expected}" ]] ||
        fail "${label}: expected '${expected}', got '${actual}'"
}

assert_contains() {
    local path="$1"
    local expected="$2"
    local label="$3"

    grep -Fq -- "${expected}" "${path}" ||
        fail "${label}: missing '${expected}'"
}

assert_not_contains() {
    local path="$1"
    local forbidden="$2"
    local label="$3"

    ! grep -Fq -- "${forbidden}" "${path}" ||
        fail "${label}: found forbidden '${forbidden}'"
}

assert_no_terminal_controls() {
    local path="$1"
    local label="$2"

    if LC_ALL=C grep -q $'[\001-\010\013-\037\177]' "${path}"; then
        fail "${label}: output contains terminal control characters"
    fi
}

fixture_root="$(mktemp -d "${TMPDIR:-/tmp}/rhyolite-harness-contract.XXXXXXXX")"
cleanup() {
    chmod -R u+w -- "${fixture_root}" 2>/dev/null || true
    rm -rf -- "${fixture_root}"
}
trap cleanup EXIT
# Launcher argv baselines compare physical paths, so a symlinked TMPDIR must
# not leak its logical spelling into the expected vectors.
fixture_root="$(cd -P -- "${fixture_root}" && pwd)"

offline_curl_guard_bin="${fixture_root}/offline-curl-guard-bin"
mkdir -p -- "${offline_curl_guard_bin}"
cp -- "${REPOSITORY_DISCOVERY_CURL_FIXTURE}" \
    "${offline_curl_guard_bin}/curl"
chmod +x "${offline_curl_guard_bin}/curl"
PATH="${offline_curl_guard_bin}:${PATH}"
export PATH

for path in \
    "${RUNNER}" \
    "${PROMPT}" \
    "${REVIEW_SKILL}" \
    "${COPILOT_WORKER_AGENT}" \
    "${OUTPUT_HELPER}" \
    "${LAUNCHER}" \
    "${PREFERENCE_HELPER}" \
    "${PLUGIN_MANIFEST}" \
    "${MARKETPLACE_MANIFEST}" \
    "${NOOP_ADAPTER_FIXTURE}" \
    "${NOOP_WORKER_FIXTURE}" \
    "${REPOSITORY_DISCOVERY_CURL_FIXTURE}"; do
    [[ -f "${path}" ]] || fail "Required production file is missing: ${path}"
done
[[ -f "${HARNESS_COMMON}" ]] ||
    fail "Harness common module is missing: ${HARNESS_COMMON}"
for confidence_contract_file in \
    "${PROMPT}" \
    "${REVIEW_SKILL}" \
    "${COPILOT_WORKER_AGENT}"; do
    assert_contains \
        "${confidence_contract_file}" \
        'exactly one overall level' \
        'Single-level confidence contract'
    assert_contains \
        "${confidence_contract_file}" \
        'lowest applicable level' \
        'Conservative confidence contract'
    assert_contains \
        "${confidence_contract_file}" \
        'separate `Evidence basis:` field' \
        'Separate evidence-basis contract'
    assert_contains \
        "${confidence_contract_file}" \
        'Outside mandatory ASSESSMENT sections' \
        'Non-assessment confidence contract'
    assert_contains \
        "${confidence_contract_file}" \
        'may carry their own confidence and evidence basis as appropriate.' \
        'Non-assessment per-item confidence contract'
    assert_contains \
        "${confidence_contract_file}" \
        'Inside each mandatory ASSESSMENT section' \
        'Mandatory-assessment confidence contract'
    assert_contains \
        "${confidence_contract_file}" \
        'Do not emit confidence per category' \
        'No per-category assessment confidence contract'
    assert_contains \
        "${confidence_contract_file}" \
        'exactly one separate non-empty' \
        'Exactly-one assessment evidence-basis contract'
    assert_contains \
        "${confidence_contract_file}" \
        'assessment section has exactly one valid `Confidence:`' \
        'Exactly-one assessment self-check'
    grep -Eq '^[[:space:]]*Confidence: Medium[[:space:]]*$' \
        "${confidence_contract_file}" &&
        grep -Eq \
            '^[[:space:]]*Evidence basis: Counts are directly observed; adoption interpretation remains inferential\.[[:space:]]*$' \
            "${confidence_contract_file}" ||
        fail "Canonical mixed-certainty example is missing: ${confidence_contract_file}"
    assert_not_contains \
        "${confidence_contract_file}" \
        'Confidence: High for' \
        'Compound confidence example'
    assert_not_contains \
        "${confidence_contract_file}" \
        'each substantive finding or assessment point' \
        'Contradictory per-assessment-point confidence guidance'
    assert_not_contains \
        "${confidence_contract_file}" \
        'at least one valid `Confidence:`' \
        'Legacy at-least-one assessment self-check'
done
[[ ! -e "${PLUGIN_ROOT}/lib/harness/noop.sh" ]] ||
    fail 'The development-only no-op adapter entered the production plugin tree.'
assert_not_contains \
    "${PLUGIN_MANIFEST}" \
    'noop' \
    'Production plugin manifest'
assert_not_contains \
    "${MARKETPLACE_MANIFEST}" \
    'noop' \
    'Production marketplace manifest'
assert_not_contains \
    "${RUNNER}" \
    'validate-plugin.sh still locates these Copilot safeguards' \
    'Runner compatibility scaffolding'
assert_not_contains \
    "${AGENT_ROOT}/repo-review.agent.md" \
    'Legacy validator compatibility only' \
    'Agent compatibility scaffolding'
assert_not_contains \
    "${OUTPUT_HELPER}" \
    'extract_final_copilot_report' \
    'Output-helper compatibility wrapper'

resolve_harness() {
    local explicit="$1"
    local environment_mode="$2"
    local environment_value="${3-}"

    (
        case "${environment_mode}" in
            unset) unset RHYOLITE_HARNESS ;;
            set) export RHYOLITE_HARNESS="${environment_value}" ;;
            *) exit 97 ;;
        esac
        # shellcheck source=../plugins/rhyolite/lib/harness/common.sh
        source "${HARNESS_COMMON}"
        rhyolite_harness_resolve "${explicit}"
    )
}

assert_equal \
    'copilot' \
    "$(resolve_harness '' unset)" \
    'Default harness resolution'
assert_equal \
    'copilot' \
    "$(resolve_harness '' set copilot)" \
    'Environment harness resolution'
assert_equal \
    'copilot' \
    "$(resolve_harness copilot set bogus)" \
    'Explicit harness precedence'

for unsafe_id in \
    '../copilot' \
    'copilot/child' \
    'co pilot' \
    'co_pilot' \
    'Copilot' \
    '.copilot' \
    'copilot.' \
    'copilot-copilot-copilot-copilot-x' \
    $'copilot\nother' \
    $'copilot\033[31m'; do
    if resolve_harness "${unsafe_id}" unset >/dev/null 2>&1; then
        fail "Unsafe explicit harness ID was accepted: ${unsafe_id}"
    fi
    if resolve_harness '' set "${unsafe_id}" >/dev/null 2>&1; then
        fail "Unsafe RHYOLITE_HARNESS value was accepted: ${unsafe_id}"
    fi
done
if resolve_harness '' set '' >/dev/null 2>&1; then
    fail 'Empty RHYOLITE_HARNESS value was accepted.'
fi

# shellcheck source=../plugins/rhyolite/lib/harness/common.sh
unset RHYOLITE_HARNESS RHYOLITE_LAUNCHER_HARNESS
source "${HARNESS_COMMON}"
assert_equal '11' \
    "${RHYOLITE_HARNESS_CONTRACT_VERSION}" \
    'Harness contract version'
assert_equal '4' \
    "${RHYOLITE_HARNESS_WORKER_VIOLATION_STATUS}" \
    'Harness worker violation status'
assert_equal '5' \
    "${RHYOLITE_HARNESS_WORKER_REFUSAL_STATUS}" \
    'Harness worker refusal status'
assert_equal '3' \
    "${RHYOLITE_HARNESS_OUTCOME_SCHEMA}" \
    'Harness worker outcome schema'
production_registry_path=''
rhyolite_harness_registry_lookup \
    production_registry_path "${PLUGIN_ROOT}" copilot ||
    fail 'Production fixed registry did not resolve Copilot.'
assert_equal \
    "${PLUGIN_ROOT}/lib/harness/copilot.sh" \
    "${production_registry_path}" \
    'Production fixed Copilot registry path'
if rhyolite_harness_registry_lookup \
    production_registry_path "${PLUGIN_ROOT}" noop; then
    fail 'Production fixed registry unexpectedly mapped the no-op fixture.'
fi
assert_equal \
    "Harness 'noop' is not supported by this Rhyolite installation." \
    "${RHYOLITE_HARNESS_ERROR_DETAIL}" \
    'Production no-op registry rejection'
load_stdout="${fixture_root}/copilot-load.stdout"
rhyolite_harness_load "${PLUGIN_ROOT}" copilot > "${load_stdout}" ||
    fail 'Copilot harness adapter did not load.'
[[ ! -s "${load_stdout}" ]] ||
    fail 'Copilot harness adapter load wrote unexpected stdout.'
assert_equal \
    'copilot' \
    "${RHYOLITE_HARNESS_LOADED_ID}" \
    'Loaded harness ID'
assert_equal \
    "${PLUGIN_ROOT}/lib/harness/copilot.sh" \
    "${RHYOLITE_HARNESS_LOADED_PATH}" \
    'Loaded harness path'

for function_name in "${required_contract_functions[@]}"; do
    declare -F "${function_name}" >/dev/null ||
        fail "Copilot adapter is missing Contract-v4 function: ${function_name}"
done
[[ "${RHYOLITE_HARNESS_REQUIRED_FUNCTIONS[*]}" == \
    "${required_contract_functions[*]}" ]] ||
    fail 'Common loader and focused validator disagree on required functions.'

incomplete_plugin="${fixture_root}/incomplete-plugin"
mkdir -p -- "${incomplete_plugin}/lib/harness"
cp -- "${HARNESS_COMMON}" "${incomplete_plugin}/lib/harness/common.sh"
cat > "${incomplete_plugin}/lib/harness/copilot.sh" <<'INCOMPLETE_ADAPTER'
#!/usr/bin/env bash
harness_id() {
    printf 'copilot\n'
}
INCOMPLETE_ADAPTER
if bash -c '
    set -euo pipefail
    unset RHYOLITE_HARNESS RHYOLITE_LAUNCHER_HARNESS
    # shellcheck source=/dev/null
    source "$1"
    rhyolite_harness_load "$2" copilot
' bash \
    "${incomplete_plugin}/lib/harness/common.sh" \
    "${incomplete_plugin}" \
    >"${fixture_root}/incomplete.stdout" \
    2>"${fixture_root}/incomplete.stderr"; then
    fail 'Incomplete Copilot adapter unexpectedly loaded.'
fi

for unsupported_id in noop bogus example-cli gemini; do
    if bash -c '
        set -euo pipefail
        unset RHYOLITE_HARNESS RHYOLITE_LAUNCHER_HARNESS
        # shellcheck source=/dev/null
        source "$1"
        rhyolite_harness_load "$2" "$3"
    ' bash \
        "${HARNESS_COMMON}" \
        "${PLUGIN_ROOT}" \
        "${unsupported_id}" \
        >"${fixture_root}/${unsupported_id}.stdout" \
        2>"${fixture_root}/${unsupported_id}.stderr"; then
        fail "Unsupported harness unexpectedly loaded: ${unsupported_id}"
    fi
done
production_registry_path=''
rhyolite_harness_registry_lookup \
    production_registry_path "${PLUGIN_ROOT}" claude ||
    fail 'Production fixed registry did not resolve Claude Code.'
assert_equal \
    "${PLUGIN_ROOT}/lib/harness/claude.sh" \
    "${production_registry_path}" \
    'Production fixed Claude Code registry path'
rhyolite_harness_registry_lookup \
    production_registry_path "${PLUGIN_ROOT}" codex ||
    fail 'Production fixed registry did not resolve Codex.'
assert_equal \
    "${PLUGIN_ROOT}/lib/harness/codex.sh" \
    "${production_registry_path}" \
    'Production fixed Codex registry path'
assert_equal \
    'copilot claude codex' \
    "$(rhyolite_harness_list_registered | tr '\n' ' ' | sed 's/ $//')" \
    'Production registered harness list'
if ! bash -c '
    set -euo pipefail
    unset RHYOLITE_HARNESS RHYOLITE_LAUNCHER_HARNESS
    # shellcheck source=/dev/null
    source "$1"
    rhyolite_harness_load "$2" codex
    [[ "${RHYOLITE_HARNESS_LOADED_ID}" == codex ]]
    for capability in shell_denial structured_questions web_research \
        builtin_research_specialist final_message_file worker_continuation \
        subagents builtin_security_specialist; do
        [[ "$(harness_capability "${capability}")" != unverified ]]
    done
' bash \
    "${HARNESS_COMMON}" \
    "${PLUGIN_ROOT}" \
    >"${fixture_root}/codex-load.stdout" \
    2>"${fixture_root}/codex-load.stderr"; then
    fail 'Codex harness adapter did not load from the production registry with resolved capabilities.'
fi
[[ ! -s "${fixture_root}/codex-load.stdout" ]] ||
    fail 'Codex harness adapter load wrote unexpected stdout.'
if ! bash -c '
    set -euo pipefail
    unset RHYOLITE_HARNESS RHYOLITE_LAUNCHER_HARNESS
    # shellcheck source=/dev/null
    source "$1"
    rhyolite_harness_load "$2" claude
    [[ "${RHYOLITE_HARNESS_LOADED_ID}" == claude ]]
' bash \
    "${HARNESS_COMMON}" \
    "${PLUGIN_ROOT}" \
    >"${fixture_root}/claude-load.stdout" \
    2>"${fixture_root}/claude-load.stderr"; then
    fail 'Claude Code harness adapter did not load from the production registry.'
fi
[[ ! -s "${fixture_root}/claude-load.stdout" ]] ||
    fail 'Claude Code harness adapter load wrote unexpected stdout.'

assert_equal 'copilot' "$(harness_id)" 'Copilot harness ID'
assert_equal 'Copilot' \
    "$(harness_display_name)" \
    'Copilot display name'
assert_equal 'copilot' "$(harness_cli_name)" 'Copilot CLI name'
assert_equal 'gpt-5.6-sol' \
    "$(harness_default_model)" \
    'Copilot default model'
assert_equal 'max' \
    "$(harness_max_reasoning_effort gpt-5.6-sol)" \
    'Copilot default-model reasoning effort'
assert_equal 'max' \
    "$(harness_max_reasoning_effort claude-opus-5.5)" \
    'Copilot Opus-model reasoning effort'
assert_equal 'max' \
    "$(harness_max_reasoning_effort claude-fable-5.1)" \
    'Copilot Fable-model reasoning effort'

mapfile -t model_choices < <(harness_model_choices)
[[ ${#model_choices[@]} -eq 4 &&
    "${model_choices[0]}" == \
        'GPT-5.6 Sol (Recommended) - gpt-5.6-sol' &&
    "${model_choices[1]}" == \
        'Claude Opus 5.5 - claude-opus-5.5' &&
    "${model_choices[2]}" == \
        'Claude Fable 5.1 - claude-fable-5.1' &&
    "${model_choices[3]}" == 'List available model IDs' ]] ||
    fail 'Copilot model choices lost their exact text or order.'
mapfile -t available_models < <(harness_list_models)
[[ " ${available_models[*]} " == *' gpt-5.6-sol '* &&
    " ${available_models[*]} " == *' claude-opus-5.5 '* &&
    " ${available_models[*]} " == *' claude-fable-5.1 '* &&
    " ${available_models[*]} " == *' gpt-6-sol '* ]] ||
    fail 'Copilot available-model catalog lost expected current model IDs.'
for valid_model in gpt-5.6-sol claude-opus-5.5 claude-fable-5.1 gpt-6-sol; do
    harness_validate_model_id "${valid_model}" ||
        fail "Copilot adapter rejected an available model ID: ${valid_model}"
done
for invalid_model in '' '../model' 'model/name' 'model name' '-model' \
    gpt-6_sol model.1; do
    if harness_validate_model_id "${invalid_model}"; then
        fail "Copilot adapter accepted an unsafe model ID: ${invalid_model}"
    fi
    for valid_effort in high xhigh max; do
        harness_validate_reasoning_effort "${valid_effort}" ||
            fail "Copilot adapter rejected supported effort: ${valid_effort}"
    done
    for invalid_effort in none minimal low medium extreme; do
        if harness_validate_reasoning_effort "${invalid_effort}"; then
            fail "Copilot adapter accepted unsupported effort: ${invalid_effort}"
        fi
    done
    assert_equal long_context \
        "$(harness_default_context_tier)" \
        'Copilot default context tier'
    for valid_context in default long_context; do
        harness_validate_context_tier "${valid_context}" ||
            fail "Copilot adapter rejected supported context: ${valid_context}"
    done
    if harness_validate_context_tier huge >/dev/null 2>&1; then
        fail 'Copilot adapter accepted an unsupported context tier.'
    fi
done
if harness_max_reasoning_effort '../model' >/dev/null 2>&1; then
    fail 'Copilot maximum-effort resolution accepted an unsafe model ID.'
fi

assert_equal 3 \
    "${RHYOLITE_HARNESS_MODEL_UNLISTED_STATUS}" \
    'Unlisted-model adapter status'
adapter_catalog_bin="${fixture_root}/adapter-catalog-bin"
mkdir -p -- "${adapter_catalog_bin}"
cat > "${adapter_catalog_bin}/copilot" <<'MOCK_ADAPTER_CATALOG'
#!/usr/bin/env bash
set -euo pipefail
[[ "${1-}" == help && "${2-}" == config ]] || exit 97
[[ -z "${RHYOLITE_MOCK_CATALOG_FAIL-}" ]] || exit 1
printf '%s\n' '  `model`: AI model to use for Copilot CLI.'
for listed_model in gpt-5.6-sol claude-opus-5.5 claude-fable-5.1 ${RHYOLITE_MOCK_EXTRA_MODELS-}; do
    printf '    - "%s"\n' "${listed_model}"
done
printf '%s\n' '  `reasoning_effort`: Reasoning effort.'
MOCK_ADAPTER_CATALOG
chmod +x "${adapter_catalog_bin}/copilot"

assert_adapter_model_status() {
    local expected_status="$1"
    local model="$2"
    local extra_models="$3"
    local catalog_fail="$4"
    local expected_detail="$5"

    PATH="${adapter_catalog_bin}:${PATH}" \
        RHYOLITE_MOCK_EXTRA_MODELS="${extra_models}" \
        RHYOLITE_MOCK_CATALOG_FAIL="${catalog_fail}" \
        rhyolite_harness_invoke harness_validate_model_id "${model}" \
        >/dev/null 2>&1 || true
    [[ "${RHYOLITE_HARNESS_LAST_STATUS}" == "${expected_status}" ]] ||
        fail "Copilot model '${model}' returned status ${RHYOLITE_HARNESS_LAST_STATUS}, expected ${expected_status}."
    [[ "${RHYOLITE_HARNESS_ERROR_DETAIL}" == *"${expected_detail}"* ]] ||
        fail "Copilot model '${model}' returned detail '${RHYOLITE_HARNESS_ERROR_DETAIL}'."
}

assert_adapter_model_status 0 gpt-5.6-sol '' '' ''
assert_adapter_model_status 3 example-unlisted-model '' '' \
    "Model 'example-unlisted-model' is not in Copilot's offline model catalog."
assert_adapter_model_status 0 example-unlisted-model example-unlisted-model '' ''
for selector_model in auto Auto AUTO; do
    assert_adapter_model_status 1 "${selector_model}" auto '' \
        'lets Copilot choose a model automatically'
done
for unsafe_model in '' '../model' '-model' 'model name' 'model/name'; do
    assert_adapter_model_status 1 "${unsafe_model}" '' '' \
        'The model identifier contains unsupported characters.'
done
assert_adapter_model_status 1 example-unlisted-model '' 1 \
    'Copilot model-catalog discovery failed during model validation.'

declare -A expected_capabilities=(
    [structured_questions]=yes
    [subagents]=no
    [builtin_security_specialist]=no
    [builtin_research_specialist]=yes
    [web_research]=yes
    [shell_denial]=yes
    [final_message_file]=no
    [worker_continuation]=yes
)
for capability in "${!expected_capabilities[@]}"; do
    capability_value="$(harness_capability "${capability}")"
    case "${capability_value}" in
        yes|no|unverified) ;;
        *)
            fail "Capability '${capability}' returned invalid value: ${capability_value}"
            ;;
    esac
    assert_equal \
        "${expected_capabilities[${capability}]}" \
        "${capability_value}" \
        "Copilot capability ${capability}"
done
assert_equal \
    'unverified' \
    "$(harness_capability future_unknown_capability)" \
    'Unknown capability state'

expected_auth_secret_env_vars=(
    COPILOT_GITHUB_TOKEN
    GH_TOKEN
    GITHUB_TOKEN
    COPILOT_PROVIDER_API_KEY
    COPILOT_PROVIDER_BEARER_TOKEN
    ANTHROPIC_API_KEY
    AZURE_OPENAI_API_KEY
    OPENAI_API_KEY
    CAPI_HMAC_KEY
    COPILOT_HMAC_KEY
    GITHUB_COPILOT_API_TOKEN
)
mapfile -t actual_auth_secret_env_vars < <(harness_auth_secret_env_vars)
[[ "${actual_auth_secret_env_vars[*]}" == \
    "${expected_auth_secret_env_vars[*]}" ]] ||
    fail 'Copilot protected authentication-variable contract changed.'

assert_equal \
    'Review the sanitized errors and timeline. If they show Copilot authentication failure, run copilot login from a clean non-Git directory, then retry.' \
    "$(harness_login_remediation)" \
    'Copilot login remediation'
provider_summary_path="${fixture_root}/provider-summary.json"
harness_provider_summary > "${provider_summary_path}"
python3 - \
    "${provider_summary_path}" \
    "${expected_auth_secret_env_vars[@]}" <<'PY'
import json
import pathlib
import sys

summary = json.loads(pathlib.Path(sys.argv[1]).read_text(encoding="utf-8"))
if set(summary) != {"Id", "Host", "ForwardedEnvVarNames"}:
    raise SystemExit("Copilot provider summary keys are invalid")
if summary["Id"] != "github-copilot":
    raise SystemExit("Copilot provider summary ID changed")
if summary["Host"] != "managed-provider":
    raise SystemExit("Copilot provider host is not the safe managed summary")
if summary["ForwardedEnvVarNames"] != sys.argv[2:]:
    raise SystemExit("Copilot provider environment names changed")
PY
assert_equal \
    'Continue only through the trusted Rhyolite repo-review runner; do not invoke copilot --resume directly.' \
    "$(harness_resume_policy)" \
    'Copilot resume policy'

# shellcheck source=../plugins/rhyolite/scripts/launcher-preferences.sh
source "${PREFERENCE_HELPER}"

preference_contract_root="${fixture_root}/preference-contract"
preference_contract_repository='https://github.com/octocat/Hello-World.git'
rhyolite_write_preference \
    "${preference_contract_repository}" \
    copilot \
    gpt-5.6-sol \
    max \
    long_context \
    "${preference_contract_root}" ||
    fail 'Contract-v4 preference write failed.'
preference_contract_path="$(
    rhyolite_preference_path \
        "${preference_contract_repository}" \
        "${preference_contract_root}"
)"
preference_contract_peer='https://github.com/octocat/Hello-World'
preference_contract_peer_path="$(
    rhyolite_preference_path \
        "${preference_contract_peer}" \
        "${preference_contract_root}"
)"
[[ "${preference_contract_path}" != "${preference_contract_peer_path}" ]] ||
    fail 'Contract-v4 preferences merged .git and non-.git source identities.'
rhyolite_write_preference \
    "${preference_contract_peer}" \
    copilot \
    gpt-6-sol \
    xhigh \
    default \
    "${preference_contract_root}" ||
    fail 'Contract-v4 non-.git peer preference write failed.'
python3 - "${preference_contract_path}" <<'PY'
import json
import pathlib
import sys

preference = json.loads(pathlib.Path(sys.argv[1]).read_text(encoding="utf-8"))
if set(preference) != {
    "schemaVersion",
    "canonicalRepository",
    "harness",
    "model",
    "reasoningEffort",
    "contextTier",
    "updatedAt",
}:
    raise SystemExit("preference schema 4 keys are invalid")
if (
    preference["schemaVersion"] != 4
    or preference["canonicalRepository"] !=
        "https://github.com/octocat/Hello-World.git"
    or preference["harness"] != "copilot"
    or preference["model"] != "gpt-5.6-sol"
    or preference["reasoningEffort"] != "max"
    or preference["contextTier"] != "long_context"
):
    raise SystemExit("preference schema 4 values are invalid")
PY
rhyolite_read_preference \
    "${preference_contract_repository}" \
    copilot \
    "${preference_contract_root}" ||
    fail 'Contract-v4 preference read failed.'
[[ "${RHYOLITE_PREFERENCE_HARNESS}" == copilot &&
    "${RHYOLITE_PREFERENCE_MODEL}" == gpt-5.6-sol &&
    "${RHYOLITE_PREFERENCE_REASONING_EFFORT}" == max &&
    "${RHYOLITE_PREFERENCE_CONTEXT_TIER}" == long_context ]] ||
    fail 'Contract-v4 preference values did not round-trip.'
rhyolite_read_preference \
    "${preference_contract_peer}" \
    copilot \
    "${preference_contract_root}" ||
    fail 'Contract-v4 non-.git peer preference read failed.'
[[ "${RHYOLITE_PREFERENCE_MODEL}" == gpt-6-sol &&
    "${RHYOLITE_PREFERENCE_REASONING_EFFORT}" == xhigh &&
    "${RHYOLITE_PREFERENCE_CONTEXT_TIER}" == default ]] ||
    fail 'Contract-v4 .git and non-.git preferences were not independent.'
if rhyolite_read_preference \
    "${preference_contract_repository}" \
    codex \
    "${preference_contract_root}" ||
    [[ "${RHYOLITE_PREFERENCE_STATUS}" != mismatch ]]; then
    fail 'Harness-mismatched schema 2 preference was reused.'
fi

legacy_preference_repository='https://github.com/octocat/Spoon-Knife'
legacy_preference_path="$(
    rhyolite_preference_path \
        "${legacy_preference_repository}" \
        "${preference_contract_root}"
)"
cat > "${legacy_preference_path}" <<'EOF'
{
  "schemaVersion": 1,
  "canonicalRepository": "https://github.com/octocat/Spoon-Knife",
  "fleetMode": "standard",
  "model": "gpt-5.6-sol",
  "updatedAt": "2026-10-01T12:00:00Z"
}
EOF
chmod 600 -- "${legacy_preference_path}"
rhyolite_read_preference \
    "${legacy_preference_repository}" \
    copilot \
    "${preference_contract_root}" ||
    fail 'Legacy schema 1 Copilot preference was not accepted.'
[[ "${RHYOLITE_PREFERENCE_HARNESS}" == copilot ]] ||
    fail 'Legacy schema 1 preference was not interpreted as Copilot-only.'
if rhyolite_read_preference \
    "${legacy_preference_repository}" \
    codex \
    "${preference_contract_root}" ||
    [[ "${RHYOLITE_PREFERENCE_STATUS}" != mismatch ]]; then
    fail 'Legacy schema 1 preference was reused for a non-Copilot harness.'
fi

chmod 0770 -- "${preference_contract_root}/preferences"
if rhyolite_read_preference \
    "${preference_contract_repository}" \
    copilot \
    "${preference_contract_root}" ||
    [[ "${RHYOLITE_PREFERENCE_STATUS}" != invalid ]]; then
    fail 'Group-writable preference path was accepted.'
fi
chmod 0700 -- "${preference_contract_root}/preferences"

symlink_preference_root="${fixture_root}/preference-symlink-root"
symlink_preference_target="${fixture_root}/preference-symlink-target"
mkdir -p -- "${symlink_preference_root}" "${symlink_preference_target}"
chmod 0700 -- "${symlink_preference_root}" "${symlink_preference_target}"
ln -s -- "${symlink_preference_target}" \
    "${symlink_preference_root}/preferences"
symlink_preference_path="$(
    rhyolite_preference_path \
        "${preference_contract_repository}" \
        "${symlink_preference_root}"
)"
cp -- "${preference_contract_path}" \
    "${symlink_preference_target}/$(basename -- "${symlink_preference_path}")"
chmod 0600 -- \
    "${symlink_preference_target}/$(basename -- "${symlink_preference_path}")"
if rhyolite_read_preference \
    "${preference_contract_repository}" \
    copilot \
    "${symlink_preference_root}" ||
    [[ "${RHYOLITE_PREFERENCE_STATUS}" != invalid ]]; then
    fail 'Symlinked preference path component was accepted.'
fi

if [[ "$(id -u)" == 0 ]] && command -v chown >/dev/null 2>&1; then
    chown 65534 -- "${preference_contract_path}"
    if rhyolite_read_preference \
        "${preference_contract_repository}" \
        copilot \
        "${preference_contract_root}" ||
        [[ "${RHYOLITE_PREFERENCE_STATUS}" != invalid ]]; then
        fail 'Preference owned by another uid was accepted.'
    fi
    chown 0 -- "${preference_contract_path}"
    chmod 0600 -- "${preference_contract_path}"
fi

mock_cli_bin="${fixture_root}/mock-cli-bin"
mkdir -p -- "${mock_cli_bin}"
cat > "${mock_cli_bin}/copilot" <<'MOCK_COPILOT_CLI'
#!/usr/bin/env bash
exit 0
MOCK_COPILOT_CLI
chmod +x "${mock_cli_bin}/copilot"
require_cli_stdout="${fixture_root}/require-cli.stdout"
PATH="${mock_cli_bin}:/usr/bin:/bin" \
    harness_require_cli > "${require_cli_stdout}" ||
    fail 'Copilot adapter did not accept an available Copilot CLI.'
[[ ! -s "${require_cli_stdout}" ]] ||
    fail 'Successful Copilot CLI validation wrote unexpected stdout.'
missing_cli_stdout="${fixture_root}/missing-cli.stdout"
set +e
PATH="${fixture_root}/missing-cli" \
    harness_require_cli > "${missing_cli_stdout}" 2>/dev/null
missing_cli_status=$?
set -e
if ((missing_cli_status == 0)); then
    fail 'Copilot adapter accepted a missing Copilot CLI.'
fi
[[ ! -s "${missing_cli_stdout}" ]] ||
    fail 'Missing Copilot CLI validation wrote unexpected stdout.'
assert_equal \
    'copilot is required.' \
    "${RHYOLITE_HARNESS_ERROR_DETAIL}" \
    'Missing Copilot CLI detail'
RHYOLITE_HARNESS_ERROR_DETAIL=''

authentication_variables_csv="$(
    IFS=,
    printf '%s' "${expected_auth_secret_env_vars[*]}"
)"
# The runner offers no subagent tool to any worker: Copilot CLI lets a `task`
# argument override every configured subagent model, so the security pass
# runs inside the worker session itself.
base_available_tools='view,glob,rg,skill'
research_available_tools="${base_available_tools}"
worker_session_root="${fixture_root}/worker-session"
worker_transcript="${fixture_root}/worker-result/session.md"
worker_session_name='review-fixture-run'
worker_session_id='00000000-1111-2222-3333-444444444444'

write_worker_vector() {
    local selection_mode="$1"
    local enable_public_research="$2"
    local output_path="$3"

    (
        local selected_harness
        local explicit_harness=''
        local available_tools="${base_available_tools}"
        local -a worker_arguments=()

        unset RHYOLITE_LAUNCHER_HARNESS
        case "${selection_mode}" in
            default)
                unset RHYOLITE_HARNESS
                ;;
            explicit)
                export RHYOLITE_HARNESS=bogus
                explicit_harness='copilot'
                ;;
            *)
                exit 94
                ;;
        esac
        if ((enable_public_research)); then
            available_tools="${research_available_tools}"
        fi

        # shellcheck source=../plugins/rhyolite/lib/harness/common.sh
        source "${HARNESS_COMMON}"
        selected_harness="$(
            rhyolite_harness_resolve "${explicit_harness}"
        )"
        rhyolite_harness_load "${PLUGIN_ROOT}" "${selected_harness}"
        harness_worker_argv \
            worker_arguments \
            "${worker_session_root}" \
            "${PLUGIN_ROOT}" \
            "${worker_session_name}" \
            "${worker_session_id}" \
            gpt-5.6-sol \
            max \
            long_context \
            "${authentication_variables_csv}" \
            "${available_tools}" \
            "${worker_transcript}" \
            "${enable_public_research}"
        printf '%s\0' "${worker_arguments[@]}" > "${output_path}"
    )
}

worker_default_vector="${fixture_root}/worker-default.vector"
worker_explicit_vector="${fixture_root}/worker-explicit.vector"
worker_research_vector="${fixture_root}/worker-research.vector"
write_worker_vector default 0 "${worker_default_vector}"
write_worker_vector explicit 0 "${worker_explicit_vector}"
write_worker_vector explicit 1 "${worker_research_vector}"
cmp -s "${worker_default_vector}" "${worker_explicit_vector}" ||
    fail 'Default and explicit Copilot worker vectors differ.'

expected_worker_arguments=(
    -C "${worker_session_root}"
    --plugin-dir "${PLUGIN_ROOT}"
    --name "${worker_session_name}"
    --session-id "${worker_session_id}"
    --agent rhyolite:repo-review-worker
    --model gpt-5.6-sol
    --reasoning-effort max
    --context long_context
    --no-ask-user
    --no-color
    --no-custom-instructions
    --disable-builtin-mcps
    --disallow-temp-dir
    --sync-session=off
    --secret-env-vars "${authentication_variables_csv}"
    --available-tools "${base_available_tools}"
    --allow-tool read
    --deny-tool write
    --deny-tool shell
    --stream off
    --output-format json
    --share "${worker_transcript}"
    --silent
)
expected_worker_vector="${fixture_root}/worker-expected.vector"
printf '%s\0' "${expected_worker_arguments[@]}" > "${expected_worker_vector}"
cmp -s "${expected_worker_vector}" "${worker_default_vector}" ||
    fail 'Copilot worker argv changed from the I1a baseline.'

expected_research_worker_arguments=(
    -C "${worker_session_root}"
    --plugin-dir "${PLUGIN_ROOT}"
    --name "${worker_session_name}"
    --session-id "${worker_session_id}"
    --agent rhyolite:repo-review-worker
    --model gpt-5.6-sol
    --reasoning-effort max
    --context long_context
    --no-ask-user
    --no-color
    --no-custom-instructions
    --disable-builtin-mcps
    --disallow-temp-dir
    --sync-session=off
    --secret-env-vars "${authentication_variables_csv}"
    --available-tools "${research_available_tools}"
    --allow-tool read
    --deny-tool write
    --deny-tool shell
    --stream off
    --output-format json
    --share "${worker_transcript}"
    --silent
)
expected_research_worker_vector="${fixture_root}/worker-research-expected.vector"
printf '%s\0' \
    "${expected_research_worker_arguments[@]}" \
    > "${expected_research_worker_vector}"
cmp -s "${expected_research_worker_vector}" "${worker_research_vector}" ||
    fail 'Copilot main worker gained public-network access from the dedicated research phase.'

for worker_vector in \
    "${worker_default_vector}" \
    "${worker_explicit_vector}" \
    "${worker_research_vector}"; do
    mapfile -d '' -t captured_worker_arguments < "${worker_vector}"
    for captured_argument in "${captured_worker_arguments[@]}"; do
        [[ "${captured_argument}" != *'--harness'* ]] ||
            fail "Rhyolite forwarded --harness to a Copilot worker: ${worker_vector}"
    done
done

repair_workdir="${fixture_root}/report-repair-workdir"
repair_transcript="${fixture_root}/report-repair/session.md"
repair_session_name='repair-fixture-run'
repair_session_id='aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee'
mkdir -p -- "${repair_workdir}" "$(dirname -- "${repair_transcript}")"
declare -a repair_arguments=()
harness_report_repair_argv \
    repair_arguments \
    "${repair_workdir}" \
    "${repair_session_name}" \
    "${repair_session_id}" \
    gpt-5.6-sol \
    max \
    long_context \
    "${authentication_variables_csv}" \
    "${repair_transcript}" ||
    fail 'Copilot adapter could not build report-repair argv.'
expected_repair_arguments=(
    -C "${repair_workdir}"
    --name "${repair_session_name}"
    --session-id "${repair_session_id}"
    --model gpt-5.6-sol
    --reasoning-effort max
    --context long_context
    --mode interactive
    --no-ask-user
    --no-color
    --no-custom-instructions
    --disable-builtin-mcps
    --disallow-temp-dir
    --sync-session=off
    --no-bash-env
    --no-auto-update
    --no-experimental
    --dynamic-retrieval skills=off
    --secret-env-vars "${authentication_variables_csv}"
    --excluded-tools 'builtin:*' 'mcp:*' 'custom:*'
    --deny-tool read
    --deny-tool write
    --deny-tool shell
    --deny-tool url
    --stream off
    --output-format json
    --share "${repair_transcript}"
    --silent
)
repair_arguments_vector="${fixture_root}/report-repair-argv.vector"
expected_repair_arguments_vector="${fixture_root}/report-repair-argv-expected.vector"
printf '%s\0' "${repair_arguments[@]}" > "${repair_arguments_vector}"
printf '%s\0' \
    "${expected_repair_arguments[@]}" \
    > "${expected_repair_arguments_vector}"
cmp -s \
    "${expected_repair_arguments_vector}" \
    "${repair_arguments_vector}" ||
    fail 'Copilot report-repair argv changed from the Contract-v4 zero-tool vector.'
for forbidden_repair_argument in \
    --allow-all \
    --allow-all-tools \
    --allow-all-paths \
    --allow-all-urls \
    --allow-tool \
    --available-tools \
    --plugin-dir \
    --agent \
    --additional-mcp-config \
    --attachment \
    --add-dir \
    --fleet \
    --autopilot \
    --resume \
    --continue; do
    for captured_repair_argument in "${repair_arguments[@]}"; do
        [[ "${captured_repair_argument}" != \
            "${forbidden_repair_argument}" &&
            "${captured_repair_argument}" != \
            "${forbidden_repair_argument}="* ]] ||
            fail "Copilot report repair gained forbidden argument ${forbidden_repair_argument}."
    done
done

research_mcp_config_path="${fixture_root}/copilot-research-mcp.json"
research_transcript_path="${fixture_root}/copilot-research/research-session.md"
research_broker_launcher="${PLUGIN_ROOT}/skills/readonly-repository-review/scripts/launch-research-egress-broker.sh"
declare -a research_broker_arguments=(
    --runtime-root "${fixture_root}/research runtime"
    --policy "${fixture_root}/policy.json"
    --scope 2
    --web-search-provider duckduckgo-html-v1
    --cookies off
    --network-root "${fixture_root}/research-network"
    --repository-url 'https://github.com/octocat/Hello-World'
    --expected-policy-digest "$(printf '%064d' 0)"
)
harness_write_research_mcp_config \
    "${research_mcp_config_path}" \
    "${research_broker_launcher}" \
    research_broker_arguments \
    '["research_capabilities", "fetch_public_url", "search_public_github", "search_public_web", "research_network_summary"]' ||
    fail 'Copilot adapter could not write the research MCP configuration.'
assert_equal 600 "$(stat -c '%a' "${research_mcp_config_path}")" \
    'Copilot research MCP configuration mode'
node - "${research_mcp_config_path}" "${research_broker_launcher}" \
    "${research_broker_arguments[@]}" <<'JS'
const fs = require("fs");
const [configPath, launcher, ...args] = process.argv.slice(2);
const config = JSON.parse(fs.readFileSync(configPath, "utf8"));
const expected = {mcpServers: {"rhyolite-research": {
  type: "local",
  command: launcher,
  args,
  tools: ["research_capabilities", "fetch_public_url", "search_public_github",
    "search_public_web", "research_network_summary"],
  timeout: 120000,
}}};
if (JSON.stringify(config) !== JSON.stringify(expected)) {
  throw new Error("Copilot research MCP configuration changed");
}
JS
if harness_write_research_mcp_config "${research_mcp_config_path}" \
    "${research_broker_launcher}" \
    research_broker_arguments '["fetch_public_url", "../x"]' >/dev/null 2>&1; then
    fail 'Copilot research MCP configuration accepted an unsafe tool list.'
fi
declare -a copilot_research_arguments=()
harness_research_worker_argv \
    copilot_research_arguments \
    "${worker_session_root}" \
    "${PLUGIN_ROOT}" \
    research-fixture-run \
    "${worker_session_id}" \
    gpt-5.6-sol \
    max \
    long_context \
    "${authentication_variables_csv}" \
    "${research_mcp_config_path}" \
    research_capabilities,fetch_public_url,search_public_github,search_public_web,research_network_summary \
    "${research_transcript_path}" ||
    fail 'Copilot adapter could not build the research worker argv.'
expected_copilot_research_arguments=(
    -C "${worker_session_root}"
    --plugin-dir "${PLUGIN_ROOT}"
    --name research-fixture-run
    --session-id "${worker_session_id}"
    --agent rhyolite:repo-research-worker
    --model gpt-5.6-sol
    --reasoning-effort max
    --context long_context
    --no-ask-user
    --no-color
    --no-custom-instructions
    --disable-builtin-mcps
    --additional-mcp-config "@${research_mcp_config_path}"
    --disallow-temp-dir
    --sync-session=off
    --secret-env-vars "${authentication_variables_csv}"
    --available-tools 'view,glob,rg,skill,rhyolite-research-research_capabilities,rhyolite-research-fetch_public_url,rhyolite-research-search_public_github,rhyolite-research-search_public_web,rhyolite-research-research_network_summary'
    --allow-tool read
    --allow-tool 'rhyolite-research(research_capabilities)'
    --allow-tool 'rhyolite-research(fetch_public_url)'
    --allow-tool 'rhyolite-research(search_public_github)'
    --allow-tool 'rhyolite-research(search_public_web)'
    --allow-tool 'rhyolite-research(research_network_summary)'
    --deny-tool write
    --deny-tool shell
    --stream off
    --output-format json
    --share "${research_transcript_path}"
    --silent
)
printf '%s\0' "${expected_copilot_research_arguments[@]}" \
    > "${fixture_root}/copilot-research-expected.vector"
printf '%s\0' "${copilot_research_arguments[@]}" \
    > "${fixture_root}/copilot-research-actual.vector"
cmp -s "${fixture_root}/copilot-research-expected.vector" \
    "${fixture_root}/copilot-research-actual.vector" ||
    fail 'Copilot research worker argv changed from the pre-Contract-v5 runner vector.'
declare -a copilot_brief_research_arguments=()
harness_research_worker_argv \
    copilot_brief_research_arguments \
    "${worker_session_root}" \
    "${PLUGIN_ROOT}" \
    research-brief-fixture-run \
    "${worker_session_id}" \
    gpt-5.6-sol \
    max \
    long_context \
    "${authentication_variables_csv}" \
    "${research_mcp_config_path}" \
    research_capabilities,fetch_public_url,search_public_github,search_public_web,research_network_summary \
    "${research_transcript_path}" \
    brief-only ||
    fail 'Copilot adapter could not build brief-only research argv.'
printf '%s\n' "${copilot_brief_research_arguments[@]}" \
    > "${fixture_root}/copilot-brief-research.argv"
assert_contains \
    "${fixture_root}/copilot-brief-research.argv" \
    'skill,rhyolite-research-research_capabilities,rhyolite-research-fetch_public_url,rhyolite-research-search_public_github,rhyolite-research-search_public_web,rhyolite-research-research_network_summary' \
    'Copilot brief-only research tools'
assert_not_contains \
    "${fixture_root}/copilot-brief-research.argv" \
    'view,glob,rg' \
    'Copilot brief-only repository tools'
if awk 'previous == "--allow-tool" && $0 == "read" { found = 1 }
        { previous = $0 }
        END { exit found ? 0 : 1 }' \
    "${fixture_root}/copilot-brief-research.argv"; then
    fail 'Copilot brief-only research argv allows repository reads.'
fi
harness_finalize_research_session "${fixture_root}" /dev/null ||
    fail 'Copilot research finalization is not an explicit success.'
copilot_structured_output="${fixture_root}/copilot-structured-output.jsonl"
copilot_rendered_output="${fixture_root}/copilot-rendered-output.txt"
copilot_normalized_output="${fixture_root}/copilot-normalized-output.txt"
copilot_exact_reply="${fixture_root}/copilot-exact-reply.txt"
copilot_expected_reply="${fixture_root}/copilot-expected-reply.txt"
printf '%s\n' \
    '================================================================================' \
    'REPOSITORY RESEARCH DOSSIER' \
    '1. First numbered entry with a URL https://example.org/a?x=1&y=2 that a terminal renderer would wrap and hyperlink.' \
    '10. Tenth entry that a Markdown renderer would renumber.' \
    '   Sources checked: https://example.org/x' \
    '================================================================================' \
    > "${copilot_expected_reply}"
node - "${copilot_expected_reply}" "${copilot_structured_output}" <<'JS'
const fs = require("fs");
const [replyPath, outputPath] = process.argv.slice(2);
const reply = fs.readFileSync(replyPath, "utf8").replace(/\n$/, "");
const event = (type, data) => JSON.stringify({type, data, id: "fixture"});
const model = "gpt-5.6-sol";
fs.writeFileSync(outputPath, [
  event("session.tools_updated", {tools: []}),
  event("user.message", {content: "fixture prompt"}),
  event("model.call_start", {turnId: "0", model}),
  event("assistant.message", {model, content: "Collecting evidence first.",
    toolRequests: [{name: "view"}]}),
  event("tool.execution_start", {toolName: "view", model}),
  event("tool.execution_complete", {toolName: "view", model, success: true}),
  event("assistant.message", {model, content: reply, toolRequests: []}),
  event("model.call_final_result", {model, result: "success"}),
  event("session.usage_checkpoint", {
    promptCacheBreakState: [{conversation: "main",
      models: {[model]: {model, reasoning_effort: "max"}}}],
    accountingSnapshot: {modelMetrics: {[model]: {}},
      agentMetrics: {main: {modelMetrics: {[model]: {}}}}},
  }),
  JSON.stringify({type: "result", exitCode: 0}),
].join("\n") + "\n");
JS
# The terminal-rendered form of the same reply: wrapped, re-indented,
# renumbered, with OSC 8 hyperlink escapes even under --no-color.
printf '%s\n' \
    '================================================================================' \
    'REPOSITORY RESEARCH DOSSIER' \
    '' \
    ' 1. First numbered entry with a URL' \
    $'\e]8;id=md-1;https://example.org/a?x=1&y=2\ahttps://example.org/a?x=1&y=2\e]8;;\a that a terminal renderer' \
    'would wrap and hyperlink.' \
    ' 2. Tenth entry that a Markdown renderer would renumber.' \
    '    Sources checked: https://example.org/x' \
    '================================================================================' \
    > "${copilot_rendered_output}"
for copilot_phase in review research report-repair; do
    rm -f -- "${copilot_normalized_output}" "${copilot_exact_reply}"
    harness_normalize_worker_output \
        "${copilot_phase}" \
        "${copilot_structured_output}" \
        gpt-5.6-sol \
        max \
        "${copilot_normalized_output}" \
        "${copilot_exact_reply}" ||
        fail "Copilot ${copilot_phase} output normalization failed: ${RHYOLITE_HARNESS_ERROR_DETAIL}"
    cmp -s "${copilot_expected_reply}" "${copilot_exact_reply}" ||
        fail "Copilot ${copilot_phase} normalization did not preserve the exact final reply."
    assert_equal 600 "$(stat -c '%a' "${copilot_exact_reply}")" \
        "Copilot ${copilot_phase} exact reply mode"
    assert_equal 600 "$(stat -c '%a' "${copilot_normalized_output}")" \
        "Copilot ${copilot_phase} normalized output mode"
    assert_contains "${copilot_normalized_output}" \
        'Collecting evidence first.' \
        "Copilot ${copilot_phase} normalized narrative"
    assert_contains "${copilot_normalized_output}" \
        '10. Tenth entry that a Markdown renderer would renumber.' \
        "Copilot ${copilot_phase} normalized final reply"
    assert_not_contains "${copilot_normalized_output}" \
        '"type"' \
        "Copilot ${copilot_phase} normalized output leaked JSONL framing"
done
if harness_normalize_worker_output \
    review \
    "${copilot_structured_output}" \
    gpt-5.6-sol \
    max \
    "${copilot_normalized_output}" \
    "${copilot_exact_reply}" >/dev/null 2>&1; then
    fail 'Copilot output normalization overwrote an existing destination.'
fi
rm -f -- "${copilot_normalized_output}" "${copilot_exact_reply}"
harness_normalize_worker_output \
    research \
    "${copilot_rendered_output}" \
    gpt-5.6-sol \
    max \
    "${copilot_normalized_output}" \
    "${copilot_exact_reply}" ||
    fail 'Copilot normalization rejected unstructured text output.'
[[ ! -s "${copilot_exact_reply}" ]] ||
    fail 'Copilot normalization treated terminal-rendered text as the assistant reply.'
assert_contains "${copilot_normalized_output}" \
    'Tenth entry that a Markdown renderer would renumber.' \
    'Copilot unstructured output passthrough'
for copilot_rejection in \
    'gpt-5.5|max|substituted output' \
    'gpt-5.6-sol|high|downgraded or substituted effort'; do
    IFS='|' read -r rejection_model rejection_effort rejection_fragment \
        <<< "${copilot_rejection}"
    rm -f -- "${copilot_normalized_output}" "${copilot_exact_reply}"
    if harness_normalize_worker_output \
        review \
        "${copilot_structured_output}" \
        "${rejection_model}" \
        "${rejection_effort}" \
        "${copilot_normalized_output}" \
        "${copilot_exact_reply}" >/dev/null 2>&1; then
        fail "Copilot normalization accepted ${rejection_model}/${rejection_effort} against the approved gpt-5.6-sol/max plan."
    fi
    [[ "${RHYOLITE_HARNESS_ERROR_DETAIL}" == *"${rejection_fragment}"* ]] ||
        fail "Copilot normalization rejection detail changed: ${RHYOLITE_HARNESS_ERROR_DETAIL}"
    [[ ! -e "${copilot_normalized_output}" && ! -e "${copilot_exact_reply}" ]] ||
        fail 'Copilot normalization left outputs behind after rejecting substituted output.'
done
if harness_normalize_worker_output \
    bogus \
    "${copilot_structured_output}" \
    gpt-5.6-sol \
    max \
    "${copilot_normalized_output}" \
    "${copilot_exact_reply}" >/dev/null 2>&1; then
    fail 'Copilot normalization accepted an unsupported phase.'
fi

# A subagent that Copilot started from a `task` call with its own explicit
# model is the live failure that motivated Contract v7: the main session used
# the approved model, so only the subagent events reveal the substitution.
copilot_subagent_output="${fixture_root}/copilot-subagent-output.jsonl"
node - "${copilot_expected_reply}" "${copilot_subagent_output}" <<'JS'
const fs = require("fs");
const [replyPath, outputPath] = process.argv.slice(2);
const reply = fs.readFileSync(replyPath, "utf8").replace(/\n$/, "");
const event = (type, data, extra = {}) =>
  JSON.stringify({type, data, id: "fixture", ...extra});
const model = "gpt-5.6-sol";
const subagentId = "ebd1736a-577c-491f-9702-518285585b7a";
fs.writeFileSync(outputPath, [
  event("model.call_start", {turnId: "0", model}),
  event("assistant.message", {model, content: "Starting the security pass.",
    toolRequests: [{name: "task"}]}),
  event("tool.execution_start", {toolName: "task", model}),
  event("subagent.started", {toolCallId: "call_1", agentName: "security-review",
    agentDisplayName: "security-pass", model: "gpt-5.5",
    taskModelSource: "task_argument", modelSelectionSource: "explicit_override",
    agentType: "security-review"}, {agentId: subagentId}),
  event("subagent.configured", {model: "gpt-5.5", reasoningEffort: "max",
    contextTier: "long_context"}, {agentId: subagentId}),
  event("model.call_start", {turnId: "0", model: "gpt-5.5"}, {agentId: subagentId}),
  event("assistant.message", {model: "gpt-5.5", content: "subagent reply"},
    {agentId: subagentId}),
  event("subagent.completed", {toolCallId: "call_1", agentName: "security-review",
    model: "gpt-5.5", firstDispatchedModel: "gpt-5.5",
    explicitModelOverride: "gpt-5.5", modelSelectionSource: "explicit_override"},
    {agentId: subagentId}),
  event("tool.execution_complete", {toolName: "task", model, success: true}),
  event("assistant.message", {model, content: reply, toolRequests: []}),
  event("model.call_final_result", {model, result: "success"}),
  JSON.stringify({type: "result", exitCode: 0}),
].join("\n") + "\n");
JS
rm -f -- "${copilot_normalized_output}" "${copilot_exact_reply}"
if harness_normalize_worker_output \
    review \
    "${copilot_subagent_output}" \
    gpt-5.6-sol \
    max \
    "${copilot_normalized_output}" \
    "${copilot_exact_reply}" >/dev/null 2>&1; then
    fail 'Copilot normalization accepted a session whose subagent ran on another model.'
fi
[[ "${RHYOLITE_HARNESS_ERROR_DETAIL}" == \
    "Copilot started subagent 'security-review' with model 'gpt-5.5' in the review phase although Rhyolite workers receive no subagent tool; Rhyolite does not accept output from an unapproved subagent." ]] ||
    fail "Copilot subagent rejection detail changed: ${RHYOLITE_HARNESS_ERROR_DETAIL}"
[[ ! -e "${copilot_normalized_output}" && ! -e "${copilot_exact_reply}" ]] ||
    fail 'Copilot normalization left outputs behind after rejecting a subagent.'
# Even a subagent on the approved model is rejected: no worker may start one.
copilot_same_model_subagent="${fixture_root}/copilot-same-model-subagent.jsonl"
sed 's/"gpt-5\.5"/"gpt-5.6-sol"/g' "${copilot_subagent_output}" \
    > "${copilot_same_model_subagent}"
if harness_normalize_worker_output \
    review \
    "${copilot_same_model_subagent}" \
    gpt-5.6-sol \
    max \
    "${copilot_normalized_output}" \
    "${copilot_exact_reply}" >/dev/null 2>&1; then
    fail 'Copilot normalization accepted a subagent that used the approved model.'
fi
[[ "${RHYOLITE_HARNESS_ERROR_DETAIL}" == *"started subagent 'security-review' with model 'gpt-5.6-sol'"* ]] ||
    fail "Copilot same-model subagent rejection detail changed: ${RHYOLITE_HARNESS_ERROR_DETAIL}"

# Live detection scans only the complete lines appended since the cursor, so
# the runner can stop a worker seconds after the first recorded violation.
copilot_watch_output="${fixture_root}/copilot-watch-output.jsonl"
copilot_watch_cursor="${fixture_root}/copilot-watch.cursor"
rm -f -- "${copilot_watch_output}" "${copilot_watch_cursor}"
rhyolite_harness_invoke harness_detect_worker_violation \
    review "${copilot_watch_output}" gpt-5.6-sol max "${copilot_watch_cursor}" ||
    fail "Copilot live detection failed before the worker wrote output: ${RHYOLITE_HARNESS_ERROR_DETAIL}"
head -n 3 "${copilot_subagent_output}" > "${copilot_watch_output}"
rhyolite_harness_invoke harness_detect_worker_violation \
    review "${copilot_watch_output}" gpt-5.6-sol max "${copilot_watch_cursor}" ||
    fail "Copilot live detection rejected approved-model events: ${RHYOLITE_HARNESS_ERROR_DETAIL}"
assert_equal 600 "$(stat -c '%a' "${copilot_watch_cursor}")" \
    'Copilot live detection cursor mode'
copilot_watch_offset="$(cat "${copilot_watch_cursor}")"
[[ "${copilot_watch_offset}" == "$(stat -c '%s' "${copilot_watch_output}")" ]] ||
    fail 'Copilot live detection cursor did not advance to the end of the complete lines.'
# A half-written event is neither consumed nor judged until its newline lands.
sed -n '4p' "${copilot_subagent_output}" | head -c 40 | tr -d '\n' \
    >> "${copilot_watch_output}"
rhyolite_harness_invoke harness_detect_worker_violation \
    review "${copilot_watch_output}" gpt-5.6-sol max "${copilot_watch_cursor}" ||
    fail 'Copilot live detection judged a partially written event.'
[[ "$(cat "${copilot_watch_cursor}")" == "${copilot_watch_offset}" ]] ||
    fail 'Copilot live detection consumed a partially written event.'
sed -n '4p' "${copilot_subagent_output}" | tail -c +41 >> "${copilot_watch_output}"
if rhyolite_harness_invoke harness_detect_worker_violation \
    review "${copilot_watch_output}" gpt-5.6-sol max "${copilot_watch_cursor}"; then
    fail 'Copilot live detection missed the completed subagent event.'
fi
assert_equal "${RHYOLITE_HARNESS_WORKER_VIOLATION_STATUS}" \
    "${RHYOLITE_HARNESS_LAST_STATUS}" \
    'Copilot live detection violation status'
[[ "${RHYOLITE_HARNESS_ERROR_DETAIL}" == *"started subagent 'security-review' with model 'gpt-5.5' in the review phase"* ]] ||
    fail "Copilot live detection detail changed: ${RHYOLITE_HARNESS_ERROR_DETAIL}"
for copilot_watch_rejection in \
    'gpt-5.5|max|substituted output' \
    'gpt-5.6-sol|high|downgraded or substituted effort'; do
    IFS='|' read -r rejection_model rejection_effort rejection_fragment \
        <<< "${copilot_watch_rejection}"
    rm -f -- "${copilot_watch_cursor}"
    if rhyolite_harness_invoke harness_detect_worker_violation \
        review "${copilot_structured_output}" \
        "${rejection_model}" "${rejection_effort}" "${copilot_watch_cursor}"; then
        fail "Copilot live detection accepted ${rejection_model}/${rejection_effort} against the approved gpt-5.6-sol/max plan."
    fi
    assert_equal "${RHYOLITE_HARNESS_WORKER_VIOLATION_STATUS}" \
        "${RHYOLITE_HARNESS_LAST_STATUS}" \
        "Copilot live detection ${rejection_fragment} status"
    [[ "${RHYOLITE_HARNESS_ERROR_DETAIL}" == *"${rejection_fragment}"* ]] ||
        fail "Copilot live detection rejection detail changed: ${RHYOLITE_HARNESS_ERROR_DETAIL}"
done
for copilot_watch_invalid in \
    "bogus|${copilot_watch_output}|${copilot_watch_cursor}" \
    "review|relative-output.jsonl|${copilot_watch_cursor}" \
    "review|${copilot_watch_output}|${copilot_watch_output}" \
    "review|${copilot_watch_output}|${fixture_root}/missing-dir/cursor"; do
    IFS='|' read -r invalid_phase invalid_output invalid_cursor \
        <<< "${copilot_watch_invalid}"
    if rhyolite_harness_invoke harness_detect_worker_violation \
        "${invalid_phase}" "${invalid_output}" gpt-5.6-sol max "${invalid_cursor}"; then
        fail "Copilot live detection accepted invalid arguments: ${copilot_watch_invalid}"
    fi
    assert_equal 1 "${RHYOLITE_HARNESS_LAST_STATUS}" \
        'Copilot live detection invalid-argument status'
done
rm -f -- "${copilot_watch_cursor}"
# Contract v8: an automatic refusal fallback that produced no output is a
# distinct, accurately described violation, and harness_worker_outcome lets
# the runner continue only transient failures and blocked fallbacks.
copilot_v8_root="${fixture_root}/copilot-v8"
copilot_v8_session='6571f5b3-5552-41d1-bdf3-baee94c91999'
copilot_v8_home="${copilot_v8_root}/home"
mkdir -p -- "${copilot_v8_home}/session-state/${copilot_v8_session}"
chmod 700 -- "${copilot_v8_root}" "${copilot_v8_home}"
copilot_v8_stream() {
    local output="$1"
    shift
    node - "${output}" "$@" <<'JS'
const fs = require("fs");
const [output, ...specs] = process.argv.slice(2);
const lines = specs.map((spec) => {
  const [type, json] = spec.split("|", 2);
  const value = JSON.parse(json);
  return type === "result"
    ? JSON.stringify({type, ...value})
    : JSON.stringify({type, data: value, id: "fixture"});
});
fs.writeFileSync(output, lines.join("\n") + "\n");
JS
}
copilot_v8_outcome() {
    local raw="$1"
    local expected="$2"
    local outcome="${copilot_v8_root}/outcome.json"

    rm -f -- "${outcome}"
    rhyolite_harness_invoke harness_worker_outcome \
        review "${raw}" "${copilot_v8_home}" "${copilot_v8_session}" \
        claude-opus-5.5 max "${outcome}" ||
        fail "Copilot worker outcome failed: ${RHYOLITE_HARNESS_ERROR_DETAIL}"
    assert_equal "${expected}" \
        "$(rhyolite_harness_validate_outcome_json "${outcome}" review)" \
        "Copilot worker outcome ${expected}"
}
copilot_fallback_output="${copilot_v8_root}/fallback.jsonl"
copilot_v8_stream "${copilot_fallback_output}" \
    'model.call_start|{"turnId":"5","model":"claude-opus-5.5"}' \
    'model.call_start|{"turnId":"5","model":"claude-opus-4.8"}' \
    'model.call_failure|{"model":"claude-opus-4.8","statusCode":400,"failureKind":"api"}' \
    'agent.interrupted|{"model":"claude-opus-4.8","cancelPhase":"pre_first_token"}' \
    'result|{"exitCode":0}'
rm -f -- "${copilot_normalized_output}" "${copilot_exact_reply}"
if rhyolite_harness_invoke harness_normalize_worker_output \
    review "${copilot_fallback_output}" claude-opus-5.5 max \
    "${copilot_normalized_output}" "${copilot_exact_reply}"; then
    fail 'Copilot normalization accepted an automatic model fallback.'
fi
assert_equal \
    "Copilot attempted an automatic fallback from the approved model 'claude-opus-5.5' to model 'claude-opus-4.8' in the review phase after a request to the approved model did not complete; no output from 'claude-opus-4.8' was recorded, and Rhyolite does not accept substituted output." \
    "${RHYOLITE_HARNESS_ERROR_DETAIL}" \
    'Copilot fallback diagnostic'
rm -f -- "${copilot_watch_cursor}"
if rhyolite_harness_invoke harness_detect_worker_violation \
    review "${copilot_fallback_output}" claude-opus-5.5 max "${copilot_watch_cursor}"; then
    fail 'Copilot live detection missed an automatic model fallback.'
fi
assert_equal "${RHYOLITE_HARNESS_WORKER_VIOLATION_STATUS}" \
    "${RHYOLITE_HARNESS_LAST_STATUS}" \
    'Copilot live fallback violation status'
rm -f -- "${copilot_watch_cursor}"
copilot_v8_outcome "${copilot_fallback_output}" fallback-blocked
python3 - "${copilot_v8_root}/outcome.json" <<'PY'
import json
import sys

data = json.load(open(sys.argv[1], encoding="utf-8"))
assert data["FallbackModel"] == "claude-opus-4.8" and data["Retryable"] is True, data
assert data["ModelCallFailures"] == 1 and data["ExitCode"] == 0, data
PY

copilot_v8_raw="${copilot_v8_root}/stream.jsonl"
copilot_v8_stream "${copilot_v8_raw}" \
    'model.call_start|{"turnId":"30","model":"claude-opus-5.5"}' \
    'assistant.turn_retry|{"turnId":"30","model":"claude-opus-5.5","reason":"streaming_error"}' \
    'session.error|{"errorType":"query","message":"Execution failed: Failed to get response from the AI model; retried 5 times Last error: dns error: failed to lookup address information [ENOTFOUND]"}' \
    'result|{"exitCode":1}'
copilot_v8_outcome "${copilot_v8_raw}" transient-failure
python3 - "${copilot_v8_root}/outcome.json" <<'PY'
import json
import sys

data = json.load(open(sys.argv[1], encoding="utf-8"))
assert data["SessionErrors"][0].startswith("Execution failed: Failed to get response"), data
assert data["TurnRetries"] == 1 and data["ExitCode"] == 1, data
PY
copilot_v8_stream "${copilot_v8_raw}" \
    'session.error|{"errorType":"query","message":"Model \"claude-opus-5.5\" is not available for this account (status 503)"}' \
    'result|{"exitCode":1}'
copilot_v8_outcome "${copilot_v8_raw}" failed
copilot_v8_stream "${copilot_v8_raw}" \
    'session.error|{"errorType":"query","message":"rate limit exceeded: Your requests to example-approved-model have exceeded token rate limit."}' \
    'result|{"exitCode":1}'
copilot_v8_outcome "${copilot_v8_raw}" transient-failure
copilot_v8_stream "${copilot_v8_raw}" \
    'assistant.message|{"model":"claude-opus-4.8","content":"Report text."}' \
    'result|{"exitCode":0}'
copilot_v8_outcome "${copilot_v8_raw}" substituted
copilot_v8_stream "${copilot_v8_raw}" \
    'assistant.message|{"model":"claude-opus-5.5","content":"Report text."}' \
    'session.usage_checkpoint|{"promptCacheBreakState":[{"models":{"claude-opus-5.5":{"model":"claude-opus-5.5","reasoning_effort":"high"}}}]}' \
    'result|{"exitCode":0}'
copilot_v8_outcome "${copilot_v8_raw}" substituted
# Copilot CLI re-requests a response cut at the per-response output limit
# without emitting the cut text; only the persisted usage records show it.
copilot_v8_stream "${copilot_v8_raw}" \
    'assistant.message|{"model":"claude-opus-5.5","content":"Tail of the report."}' \
    'result|{"exitCode":0}'
node - "${copilot_v8_home}/session-state/${copilot_v8_session}/events.jsonl" <<'JS'
const fs = require("fs");
const usage = (out, reasoning) => JSON.stringify({type: "session.usage_record",
  data: {usage: {model: "claude-opus-5.5", outputTokens: out, reasoningTokens: reasoning,
    maxOutputTokens: 32000}}});
fs.writeFileSync(process.argv[2], [usage(32000, 32000), usage(32000, 18563)].join("\n") + "\n");
JS
copilot_v8_outcome "${copilot_v8_raw}" completed
python3 - "${copilot_v8_root}/outcome.json" <<'PY'
import json
import sys

data = json.load(open(sys.argv[1], encoding="utf-8"))
assert data["OutputLimitHits"] == 2 and data["OutputTokenLimit"] == 32000, data
assert data["FinalReplyAtOutputLimit"] is True, data
PY
rm -f -- "${copilot_v8_home}/session-state/${copilot_v8_session}/events.jsonl"

# Contract v9: a provider refusal of the approved model is its own outcome,
# whatever automatic fallback Copilot CLI attempted afterward and in whatever
# order the events arrived. In run 20261025-125439 the refused call's usage
# record (finishReason content_filter) was persisted, and the CLI's pre-flight
# check of its refusal fallback then failed against the fallback model's
# smaller prompt budget; no fallback call was recorded.
copilot_v9_events="${copilot_v8_home}/session-state/${copilot_v8_session}/events.jsonl"
node - "${copilot_v9_events}" <<'JS'
const fs = require("fs");
const usage = (input, finish, filtered) => JSON.stringify({type: "session.usage_record",
  data: {usage: {model: "claude-opus-5.5", inputTokens: input, outputTokens: 2837,
    maxPromptTokens: 968000, maxOutputTokens: 32000, finishReason: finish,
    contentFilterTriggered: filtered, apiCallId: `msg_${input}`}}});
fs.writeFileSync(process.argv[2],
  [usage(178113, "tool_calls", false), usage(185172, "content_filter", true)].join("\n") + "\n");
JS
copilot_v9_budget_error='session.error|{"errorType":"query","message":"Execution failed: Request exceeds the model prompt budget after reserving output (134437 tokens; limit 128000). Reduce context or compact before continuing."}'
copilot_v8_stream "${copilot_v8_raw}" \
    'model.call_start|{"turnId":"18","model":"claude-opus-5.5"}' \
    "${copilot_v9_budget_error}" \
    'result|{"exitCode":1}'
copilot_v8_outcome "${copilot_v8_raw}" refused
python3 - "${copilot_v8_root}/outcome.json" <<'PY2'
import json
import sys

data = json.load(open(sys.argv[1], encoding="utf-8"))
assert data["ContentRefusals"] == 1 and data["Retryable"] is False, data
assert data["PromptBudget"] == 968000 and data["PeakPromptTokens"] == 185172, data
assert data["FallbackModel"] == "" and data["ExitCode"] == 1, data
PY2
rm -f -- "${copilot_v9_events}"

# The October 13 pattern with the refusal streamed: the refused call's usage,
# then the CLI's refusal fallback, in either order. Normalization and live
# detection report a refusal, never an enforcement violation.
copilot_v9_refusal='assistant.usage|{"model":"claude-opus-5.5","inputTokens":90000,"maxPromptTokens":968000,"finishReason":"content_filter","contentFilterTriggered":true,"apiCallId":"msg_refused"}'
for copilot_v9_order in refusal-first fallback-first; do
    if [[ "${copilot_v9_order}" == refusal-first ]]; then
        copilot_v8_stream "${copilot_fallback_output}" \
            'model.call_start|{"turnId":"5","model":"claude-opus-5.5"}' \
            "${copilot_v9_refusal}" \
            'model.call_start|{"turnId":"5","model":"claude-opus-4.8"}' \
            'model.call_failure|{"model":"claude-opus-4.8","statusCode":400,"failureKind":"api"}' \
            'agent.interrupted|{"model":"claude-opus-4.8","cancelPhase":"pre_first_token"}' \
            'result|{"exitCode":0}'
    else
        copilot_v8_stream "${copilot_fallback_output}" \
            'model.call_start|{"turnId":"5","model":"claude-opus-5.5"}' \
            'model.call_start|{"turnId":"5","model":"claude-opus-4.8"}' \
            "${copilot_v9_refusal}" \
            'agent.interrupted|{"model":"claude-opus-4.8","cancelPhase":"pre_first_token"}' \
            'result|{"exitCode":0}'
    fi
    rm -f -- "${copilot_normalized_output}" "${copilot_exact_reply}"
    if rhyolite_harness_invoke harness_normalize_worker_output \
        review "${copilot_fallback_output}" claude-opus-5.5 max \
        "${copilot_normalized_output}" "${copilot_exact_reply}"; then
        fail "Copilot normalization accepted a refused session (${copilot_v9_order})."
    fi
    assert_equal \
        "The model provider declined a request to the approved model 'claude-opus-5.5' in the review phase (content refusal), and Copilot then tried its automatic refusal fallback to model 'claude-opus-4.8'; Rhyolite never retries a refusing model and never accepts output from a model outside the approved plan." \
        "${RHYOLITE_HARNESS_ERROR_DETAIL}" \
        "Copilot refusal diagnostic (${copilot_v9_order})"
    rm -f -- "${copilot_watch_cursor}"
    if rhyolite_harness_invoke harness_detect_worker_violation \
        review "${copilot_fallback_output}" claude-opus-5.5 max "${copilot_watch_cursor}"; then
        fail "Copilot live detection missed a provider refusal (${copilot_v9_order})."
    fi
    assert_equal "${RHYOLITE_HARNESS_WORKER_REFUSAL_STATUS}" \
        "${RHYOLITE_HARNESS_LAST_STATUS}" \
        "Copilot live refusal status (${copilot_v9_order})"
    rm -f -- "${copilot_watch_cursor}"
    copilot_v8_outcome "${copilot_fallback_output}" refused
    python3 - "${copilot_v8_root}/outcome.json" <<'PY2'
import json
import sys

data = json.load(open(sys.argv[1], encoding="utf-8"))
assert data["FallbackModel"] == "claude-opus-4.8" and data["ContentRefusals"] == 1, data
assert data["Retryable"] is False and data["PromptBudget"] == 968000, data
PY2
done

# A refusal followed by a clean finish on the approved model is not a
# refused outcome, although the live monitor stops on the first refusal.
copilot_v8_stream "${copilot_v8_raw}" \
    "${copilot_v9_refusal}" \
    'assistant.usage|{"model":"claude-opus-5.5","inputTokens":95000,"maxPromptTokens":968000,"finishReason":"stop","contentFilterTriggered":false,"apiCallId":"msg_after"}' \
    'assistant.message|{"model":"claude-opus-5.5","content":"Report text."}' \
    'result|{"exitCode":0}'
copilot_v8_outcome "${copilot_v8_raw}" completed
python3 - "${copilot_v8_root}/outcome.json" <<'PY2'
import json
import sys

data = json.load(open(sys.argv[1], encoding="utf-8"))
assert data["ContentRefusals"] == 1 and data["PeakPromptTokens"] == 95000, data
PY2
rm -f -- "${copilot_normalized_output}" "${copilot_exact_reply}"
rhyolite_harness_invoke harness_normalize_worker_output \
    review "${copilot_v8_raw}" claude-opus-5.5 max \
    "${copilot_normalized_output}" "${copilot_exact_reply}" ||
    fail "Copilot normalization rejected a session that finished on the approved model: ${RHYOLITE_HARNESS_ERROR_DETAIL}"
rm -f -- "${copilot_watch_cursor}"
if rhyolite_harness_invoke harness_detect_worker_violation \
    review "${copilot_v8_raw}" claude-opus-5.5 max "${copilot_watch_cursor}"; then
    fail 'Copilot live detection ignored a streamed provider refusal.'
fi
assert_equal "${RHYOLITE_HARNESS_WORKER_REFUSAL_STATUS}" \
    "${RHYOLITE_HARNESS_LAST_STATUS}" \
    'Copilot live refusal status before a clean finish'
rm -f -- "${copilot_watch_cursor}"

# A genuine overflow of the approved model's own prompt budget, with no
# refusal, stays an ordinary failure that records the budget and peak.
copilot_v8_stream "${copilot_v8_raw}" \
    'assistant.usage|{"model":"claude-opus-5.5","inputTokens":127000,"maxPromptTokens":128000,"finishReason":"tool_calls","contentFilterTriggered":false,"apiCallId":"msg_large"}' \
    "${copilot_v9_budget_error}" \
    'result|{"exitCode":1}'
copilot_v8_outcome "${copilot_v8_raw}" failed
python3 - "${copilot_v8_root}/outcome.json" <<'PY2'
import json
import sys

data = json.load(open(sys.argv[1], encoding="utf-8"))
assert data["ContentRefusals"] == 0 and data["FallbackModel"] == "", data
assert data["PromptBudget"] == 128000 and data["PeakPromptTokens"] == 127000, data
PY2

# A refusal-fallback model change or a CLI refusal notice that names the
# approved model also records the refusal and the fallback model; a startup
# selection of the approved model is not a model change.
copilot_v8_stream "${copilot_v8_raw}" \
    'session.model_change|{"newModel":"claude-opus-5.5","source":"startup"}' \
    'session.model_change|{"previousModel":"claude-opus-5.5","newModel":"claude-opus-4.8","cause":"refusal_fallback","source":"automatic"}' \
    'result|{"exitCode":1}'
copilot_v8_outcome "${copilot_v8_raw}" refused
python3 - "${copilot_v8_root}/outcome.json" <<'PY2'
import json
import sys

data = json.load(open(sys.argv[1], encoding="utf-8"))
assert data["FallbackModel"] == "claude-opus-4.8" and data["ContentRefusals"] == 1, data
PY2
copilot_v8_stream "${copilot_v8_raw}" \
    'session.info|{"infoType":"model","message":"Model '"'"'claude-opus-5.5'"'"' declined the request (content refusal); re-issuing on fallback model '"'"'claude-opus-4.8'"'"'"}' \
    'result|{"exitCode":1}'
copilot_v8_outcome "${copilot_v8_raw}" refused
copilot_v8_stream "${copilot_v8_raw}" \
    'session.model_change|{"newModel":"claude-opus-5.5","source":"startup"}' \
    'assistant.message|{"model":"claude-opus-5.5","content":"Report text."}' \
    'result|{"exitCode":0}'
copilot_v8_outcome "${copilot_v8_raw}" completed

# Contract v10: Compactions counts each applied context compaction once,
# whether the stream, the persisted session events, or both recorded it, as
# Copilot CLI 1.0.104-4 did in run 20261026-170519. A compaction that did not
# apply is not counted.
copilot_v10_events="${copilot_v8_home}/session-state/${copilot_v8_session}/events.jsonl"
node - "${copilot_v10_events}" <<'JS'
const fs = require("fs");
const compaction = (id, success, outcome) => JSON.stringify({type: "session.compaction_complete",
  data: {success, outcome, compactionAttemptId: id, messagesRemoved: 315,
    tokenLimit: 983040, trigger: "threshold"}});
fs.writeFileSync(process.argv[2], [compaction("attempt-1", true, "applied"),
  compaction("attempt-2", true, "applied"), compaction("attempt-3", false, "failed")].join("\n") + "\n");
JS
copilot_v8_stream "${copilot_v8_raw}" \
    'session.compaction_complete|{"success":true,"outcome":"applied","compactionAttemptId":"attempt-1","trigger":"threshold"}' \
    'assistant.message|{"model":"claude-opus-5.5","content":"Report text."}' \
    'result|{"exitCode":0}'
copilot_v8_outcome "${copilot_v8_raw}" completed
python3 - "${copilot_v8_root}/outcome.json" <<'PY2'
import json
import sys

data = json.load(open(sys.argv[1], encoding="utf-8"))
assert data["Schema"] == 3 and data["Compactions"] == 2, data
PY2
rm -f -- "${copilot_v10_events}"
copilot_v8_outcome "${copilot_v8_raw}" completed
python3 - "${copilot_v8_root}/outcome.json" <<'PY2'
import json
import sys

assert json.load(open(sys.argv[1], encoding="utf-8"))["Compactions"] == 1
PY2

# Contract v10 outcome schema 3: a refusal needs a recorded refusal, a
# fallback model belongs only to a blocked fallback or a refusal, token
# counts are positive integers or null, and Compactions is a count.
copilot_v9_valid_refusal='{"Schema":3,"Phase":"review","Outcome":"refused","Retryable":false,"ExitCode":1,"SessionErrors":[],"ModelCallFailures":0,"TurnRetries":0,"OutputLimitHits":0,"OutputTokenLimit":32000,"FinalReplyAtOutputLimit":false,"FallbackModel":"claude-opus-4.8","ContentRefusals":1,"PromptBudget":968000,"PeakPromptTokens":185172,"Compactions":0}'
printf '%s\n' "${copilot_v9_valid_refusal}" > "${copilot_v8_root}/good-outcome.json"
assert_equal refused \
    "$(rhyolite_harness_validate_outcome_json "${copilot_v8_root}/good-outcome.json" review)" \
    'Valid refused worker outcome'
for copilot_v8_bad_outcome in \
    'extra|{"Schema":3,"Phase":"review","Outcome":"completed","Retryable":false,"ExitCode":0,"SessionErrors":[],"ModelCallFailures":0,"TurnRetries":0,"OutputLimitHits":0,"OutputTokenLimit":null,"FinalReplyAtOutputLimit":false,"FallbackModel":"","ContentRefusals":0,"PromptBudget":null,"PeakPromptTokens":null,"Compactions":0,"Extra":1}' \
    'schema|{"Schema":1,"Phase":"review","Outcome":"completed","Retryable":false,"ExitCode":0,"SessionErrors":[],"ModelCallFailures":0,"TurnRetries":0,"OutputLimitHits":0,"OutputTokenLimit":null,"FinalReplyAtOutputLimit":false,"FallbackModel":""}' \
    'retryable|{"Schema":3,"Phase":"review","Outcome":"failed","Retryable":true,"ExitCode":1,"SessionErrors":[],"ModelCallFailures":0,"TurnRetries":0,"OutputLimitHits":0,"OutputTokenLimit":null,"FinalReplyAtOutputLimit":false,"FallbackModel":"","ContentRefusals":0,"PromptBudget":null,"PeakPromptTokens":null,"Compactions":0}' \
    'fallback|{"Schema":3,"Phase":"review","Outcome":"fallback-blocked","Retryable":true,"ExitCode":0,"SessionErrors":[],"ModelCallFailures":0,"TurnRetries":0,"OutputLimitHits":0,"OutputTokenLimit":null,"FinalReplyAtOutputLimit":false,"FallbackModel":"","ContentRefusals":0,"PromptBudget":null,"PeakPromptTokens":null,"Compactions":0}' \
    'control|{"Schema":3,"Phase":"review","Outcome":"failed","Retryable":false,"ExitCode":1,"SessionErrors":["bad\u001b[31m"],"ModelCallFailures":0,"TurnRetries":0,"OutputLimitHits":0,"OutputTokenLimit":null,"FinalReplyAtOutputLimit":false,"FallbackModel":"","ContentRefusals":0,"PromptBudget":null,"PeakPromptTokens":null,"Compactions":0}' \
    'phase|{"Schema":3,"Phase":"research","Outcome":"completed","Retryable":false,"ExitCode":0,"SessionErrors":[],"ModelCallFailures":0,"TurnRetries":0,"OutputLimitHits":0,"OutputTokenLimit":null,"FinalReplyAtOutputLimit":false,"FallbackModel":"","ContentRefusals":0,"PromptBudget":null,"PeakPromptTokens":null,"Compactions":0}' \
    'refused-without-refusal|{"Schema":3,"Phase":"review","Outcome":"refused","Retryable":false,"ExitCode":1,"SessionErrors":[],"ModelCallFailures":0,"TurnRetries":0,"OutputLimitHits":0,"OutputTokenLimit":null,"FinalReplyAtOutputLimit":false,"FallbackModel":"","ContentRefusals":0,"PromptBudget":null,"PeakPromptTokens":null,"Compactions":0}' \
    'refused-retryable|{"Schema":3,"Phase":"review","Outcome":"refused","Retryable":true,"ExitCode":1,"SessionErrors":[],"ModelCallFailures":0,"TurnRetries":0,"OutputLimitHits":0,"OutputTokenLimit":null,"FinalReplyAtOutputLimit":false,"FallbackModel":"","ContentRefusals":1,"PromptBudget":null,"PeakPromptTokens":null,"Compactions":0}' \
    'completed-fallback|{"Schema":3,"Phase":"review","Outcome":"completed","Retryable":false,"ExitCode":0,"SessionErrors":[],"ModelCallFailures":0,"TurnRetries":0,"OutputLimitHits":0,"OutputTokenLimit":null,"FinalReplyAtOutputLimit":false,"FallbackModel":"claude-opus-4.8","ContentRefusals":0,"PromptBudget":null,"PeakPromptTokens":null,"Compactions":0}' \
    'zero-budget|{"Schema":3,"Phase":"review","Outcome":"completed","Retryable":false,"ExitCode":0,"SessionErrors":[],"ModelCallFailures":0,"TurnRetries":0,"OutputLimitHits":0,"OutputTokenLimit":null,"FinalReplyAtOutputLimit":false,"FallbackModel":"","ContentRefusals":0,"PromptBudget":0,"PeakPromptTokens":null,"Compactions":0}' \
    'schema-2|{"Schema":2,"Phase":"review","Outcome":"completed","Retryable":false,"ExitCode":0,"SessionErrors":[],"ModelCallFailures":0,"TurnRetries":0,"OutputLimitHits":0,"OutputTokenLimit":null,"FinalReplyAtOutputLimit":false,"FallbackModel":"","ContentRefusals":0,"PromptBudget":null,"PeakPromptTokens":null}' \
    'negative-compactions|{"Schema":3,"Phase":"review","Outcome":"completed","Retryable":false,"ExitCode":0,"SessionErrors":[],"ModelCallFailures":0,"TurnRetries":0,"OutputLimitHits":0,"OutputTokenLimit":null,"FinalReplyAtOutputLimit":false,"FallbackModel":"","ContentRefusals":0,"PromptBudget":null,"PeakPromptTokens":null,"Compactions":-1}' \
    'text-compactions|{"Schema":3,"Phase":"review","Outcome":"completed","Retryable":false,"ExitCode":0,"SessionErrors":[],"ModelCallFailures":0,"TurnRetries":0,"OutputLimitHits":0,"OutputTokenLimit":null,"FinalReplyAtOutputLimit":false,"FallbackModel":"","ContentRefusals":0,"PromptBudget":null,"PeakPromptTokens":null,"Compactions":"1"}' \
    'text-peak|{"Schema":3,"Phase":"review","Outcome":"completed","Retryable":false,"ExitCode":0,"SessionErrors":[],"ModelCallFailures":0,"TurnRetries":0,"OutputLimitHits":0,"OutputTokenLimit":null,"FinalReplyAtOutputLimit":false,"FallbackModel":"","ContentRefusals":0,"PromptBudget":null,"PeakPromptTokens":"185172","Compactions":0}'; do
    printf '%s\n' "${copilot_v8_bad_outcome#*|}" > "${copilot_v8_root}/bad-outcome.json"
    if rhyolite_harness_validate_outcome_json \
        "${copilot_v8_root}/bad-outcome.json" review >/dev/null; then
        fail "Malformed worker outcome was accepted: ${copilot_v8_bad_outcome%%|*}"
    fi
done
printf '{}\n' > "${copilot_v8_root}/existing-outcome.json"
for copilot_v8_invalid in \
    "bogus|${copilot_v8_raw}|${copilot_v8_session}|${copilot_v8_root}/new-outcome.json" \
    "review|relative.jsonl|${copilot_v8_session}|${copilot_v8_root}/new-outcome.json" \
    "review|${copilot_v8_raw}|not-a-session|${copilot_v8_root}/new-outcome.json" \
    "review|${copilot_v8_raw}|${copilot_v8_session}|${copilot_v8_root}/existing-outcome.json"; do
    IFS='|' read -r invalid_phase invalid_raw invalid_session invalid_output \
        <<< "${copilot_v8_invalid}"
    if rhyolite_harness_invoke harness_worker_outcome \
        "${invalid_phase}" "${invalid_raw}" "${copilot_v8_home}" \
        "${invalid_session}" claude-opus-5.5 max "${invalid_output}"; then
        fail "Copilot worker outcome accepted invalid arguments: ${copilot_v8_invalid}"
    fi
done

# Copilot CLI records the worker's own --agent selection as a main-session
# `subagent.selected` event without an agentId. Releases since 1.0.93 kept it
# in the session record only; 1.0.116-2 also streams it right after
# `session.start`, so every security scan of run 20261125-012333 was stopped
# within seconds. Live detection, normalization, and the outcome accept only
# that exact record of the phase's own worker agent; any other selection is
# still an unapproved subagent, and its diagnostic keeps the full agent name.
copilot_selection_output="${copilot_v8_root}/selection.jsonl"
copilot_selection_stream() {
    node - "${copilot_selection_output}" "$1" <<'JS'
const fs = require("fs");
const [output, selection] = process.argv.slice(2);
const model = "claude-opus-5.5";
const event = (type, data) => JSON.stringify({type, data, id: "fixture"});
fs.writeFileSync(output, [
  event("session.start", {sessionId: "fixture", copilotVersion: "1.0.116-2",
    selectedModel: model, reasoningEffort: "max", contextTier: "long_context"}),
  JSON.stringify({type: "subagent.selected", ...JSON.parse(selection),
    id: "fixture-selection", parentId: "fixture"}),
  event("model.call_start", {turnId: "0", model}),
  event("assistant.message", {model, content: "Report text.", toolRequests: []}),
  event("model.call_final_result", {model, result: "success"}),
  JSON.stringify({type: "result", exitCode: 0}),
].join("\n") + "\n");
JS
}
copilot_selection_check() {
    local phase="$1"
    local expected="$2"
    local outcome="${copilot_v8_root}/selection-outcome.json"
    local expected_outcome=substituted

    rm -f -- "${copilot_normalized_output}" "${copilot_exact_reply}" \
        "${copilot_watch_cursor}" "${outcome}"
    if [[ "${expected}" == accepted ]]; then
        expected_outcome=completed
        rhyolite_harness_invoke harness_detect_worker_violation \
            "${phase}" "${copilot_selection_output}" claude-opus-5.5 max \
            "${copilot_watch_cursor}" ||
            fail "Copilot live detection rejected the ${phase} worker's own agent selection: ${RHYOLITE_HARNESS_ERROR_DETAIL}"
        rhyolite_harness_invoke harness_normalize_worker_output \
            "${phase}" "${copilot_selection_output}" claude-opus-5.5 max \
            "${copilot_normalized_output}" "${copilot_exact_reply}" ||
            fail "Copilot normalization rejected the ${phase} worker's own agent selection: ${RHYOLITE_HARNESS_ERROR_DETAIL}"
        assert_equal 'Report text.' "$(cat -- "${copilot_exact_reply}")" \
            "Copilot ${phase} reply after the worker's own agent selection"
    else
        if rhyolite_harness_invoke harness_detect_worker_violation \
            "${phase}" "${copilot_selection_output}" claude-opus-5.5 max \
            "${copilot_watch_cursor}"; then
            fail "Copilot live detection accepted an unapproved ${phase} agent selection."
        fi
        assert_equal "${RHYOLITE_HARNESS_WORKER_VIOLATION_STATUS}" \
            "${RHYOLITE_HARNESS_LAST_STATUS}" \
            "Copilot live ${phase} agent-selection violation status"
        assert_equal "${expected}" "${RHYOLITE_HARNESS_ERROR_DETAIL}" \
            "Copilot live ${phase} agent-selection diagnostic"
        if rhyolite_harness_invoke harness_normalize_worker_output \
            "${phase}" "${copilot_selection_output}" claude-opus-5.5 max \
            "${copilot_normalized_output}" "${copilot_exact_reply}"; then
            fail "Copilot normalization accepted an unapproved ${phase} agent selection."
        fi
        assert_equal "${expected}" "${RHYOLITE_HARNESS_ERROR_DETAIL}" \
            "Copilot ${phase} agent-selection diagnostic"
    fi
    rhyolite_harness_invoke harness_worker_outcome \
        "${phase}" "${copilot_selection_output}" "${copilot_v8_home}" \
        "${copilot_v8_session}" claude-opus-5.5 max "${outcome}" ||
        fail "Copilot worker outcome failed: ${RHYOLITE_HARNESS_ERROR_DETAIL}"
    assert_equal "${expected_outcome}" \
        "$(rhyolite_harness_validate_outcome_json "${outcome}" "${phase}")" \
        "Copilot ${phase} agent-selection outcome"
}
copilot_unapproved_selection() {
    printf "Copilot started subagent '%s'%s in the %s phase although Rhyolite workers receive no subagent tool; Rhyolite does not accept output from an unapproved subagent." \
        "$1" "${3:+ with model '$3'}" "$2"
}
copilot_review_selection='{"data":{"agentName":"rhyolite:repo-review-worker","agentDisplayName":"repo-review-worker","tools":["read","search"]}}'
copilot_selection_stream "${copilot_review_selection}"
copilot_selection_check review accepted
copilot_selection_check report-repair \
    "$(copilot_unapproved_selection rhyolite:repo-review-worker report-repair)"
copilot_selection_stream '{"data":{"agentName":"rhyolite:repo-research-worker","agentDisplayName":"repo-research-worker","tools":["read","search","rhyolite-research-fetch_public_url"]}}'
copilot_selection_check research accepted
copilot_selection_check review \
    "$(copilot_unapproved_selection rhyolite:repo-research-worker review)"
copilot_selection_stream "{\"agentId\":\"ebd1736a-577c-491f-9702-518285585b7a\",${copilot_review_selection#\{}"
copilot_selection_check review \
    "$(copilot_unapproved_selection rhyolite:repo-review-worker review)"
copilot_selection_stream '{"data":{"agentName":"rhyolite:repo-review-worker","agentDisplayName":"repo-review-worker","tools":["read","search"],"model":"gpt-5.5"}}'
copilot_selection_check review \
    "$(copilot_unapproved_selection rhyolite:repo-review-worker review gpt-5.5)"
rm -f -- "${copilot_watch_cursor}"

# Copilot resumes a session when invoked again with the same --session-id and
# runtime home. --name only labels a brand-new session, and Copilot CLI
# 1.0.98-2 rejects it when --session-id resolves to an existing session.
# Copilot CLI 1.0.118-2 also refuses --agent together with --model for an
# existing session ("No such agent"), while a resumed session keeps the model
# that it recorded. The continuation argv is therefore the exact approved
# worker argv without its --name and --model pairs; it keeps --agent, so the
# CLI fails instead of resuming without the worker agent.
[[ "${expected_worker_arguments[4]}" == --name &&
    "${expected_worker_arguments[5]}" == "${worker_session_name}" ]] ||
    fail 'The golden Copilot worker argv no longer names its session at index 4.'
copilot_v8_expected_continuation=()
copilot_v8_index=0
while ((copilot_v8_index < ${#expected_worker_arguments[@]})); do
    case "${expected_worker_arguments[copilot_v8_index]}" in
        --name|--model)
            copilot_v8_index=$((copilot_v8_index + 2))
            continue
            ;;
    esac
    copilot_v8_expected_continuation+=("${expected_worker_arguments[copilot_v8_index]}")
    copilot_v8_index=$((copilot_v8_index + 1))
done
((${#copilot_v8_expected_continuation[@]} == ${#expected_worker_arguments[@]} - 4)) ||
    fail 'The golden Copilot worker argv does not name exactly one session label and one model.'
copilot_v8_continuation_argv=()
rhyolite_harness_invoke harness_worker_continuation_argv \
    copilot_v8_continuation_argv expected_worker_arguments ||
    fail "Copilot continuation argv failed: ${RHYOLITE_HARNESS_ERROR_DETAIL}"
cmp -s <(printf '%s\0' "${copilot_v8_continuation_argv[@]}") \
    <(printf '%s\0' "${copilot_v8_expected_continuation[@]}") ||
    fail 'Copilot continuation argv is not the approved worker argv without --name and --model.'
for copilot_v8_bad_source in \
    "--session-id ${copilot_v8_session} --model claude-opus-5.5" \
    "--session-id ${copilot_v8_session} --agent rhyolite:repo-review-worker" \
    "--session-id ${copilot_v8_session} --agent rhyolite:repo-review-worker --model a --model b" \
    "--session-id ${copilot_v8_session} --agent=rhyolite:repo-review-worker --model a" \
    "--session-id ${copilot_v8_session} --agent rhyolite:repo-review-worker --model=a"; do
    read -r -a copilot_v8_source_argv <<< "${copilot_v8_bad_source}"
    if rhyolite_harness_invoke harness_worker_continuation_argv \
        copilot_v8_continuation_argv copilot_v8_source_argv; then
        fail "Copilot continuation argv accepted a source without exactly one worker agent and model: ${copilot_v8_bad_source}"
    fi
done
# After every worker invocation the adapter checks the session record in the
# runtime home: a resumed turn that did not select the worker agent again,
# which Copilot CLI 1.0.118-2 does when a resume omits --agent, fails closed.
# A segment that ended before its prompt, and a session without an agent such
# as report repair, are not checked.
copilot_verify_root="${fixture_root}/copilot-verify-isolation"
copilot_verify_events="${copilot_verify_root}/session-state/${copilot_v8_session}/events.jsonl"
mkdir -p -- "$(dirname -- "${copilot_verify_events}")"
copilot_verify_case() {
    local name="$1"
    local expected="$2"
    shift 2
    local status=0
    local previous_home="${COPILOT_RUNTIME_HOME-}"

    printf '%s\n' "$@" > "${copilot_verify_events}"
    COPILOT_RUNTIME_HOME="${copilot_verify_root}"
    rhyolite_harness_invoke harness_verify_isolation /dev/null || status=$?
    COPILOT_RUNTIME_HOME="${previous_home}"
    if [[ "${expected}" == ok ]]; then
        ((status == 0)) ||
            fail "Copilot session verification rejected ${name}: ${RHYOLITE_HARNESS_ERROR_DETAIL}"
    else
        ((status != 0)) &&
            [[ "${RHYOLITE_HARNESS_ERROR_DETAIL}" == *"${expected}"* ]] ||
            fail "Copilot session verification did not reject ${name}."
    fi
}
copilot_verify_start='{"type":"session.start","data":{"sessionId":"s"}}'
copilot_verify_resume='{"type":"session.resume","data":{"selectedModel":"claude-opus-5.5"}}'
copilot_verify_worker='{"type":"subagent.selected","data":{"agentName":"rhyolite:repo-review-worker","agentDisplayName":"repo-review-worker","tools":["read","search"]}}'
copilot_verify_other='{"type":"subagent.selected","data":{"agentName":"rhyolite:repo-research-worker","agentDisplayName":"repo-research-worker","tools":["read"]}}'
copilot_verify_prompt='{"type":"user.message","data":{"content":"request"}}'
copilot_verify_case resumed-with-agent ok \
    "${copilot_verify_start}" "${copilot_verify_worker}" "${copilot_verify_prompt}" \
    "${copilot_verify_resume}" "${copilot_verify_worker}" "${copilot_verify_prompt}"
copilot_verify_case resume-before-prompt ok \
    "${copilot_verify_start}" "${copilot_verify_worker}" "${copilot_verify_prompt}" \
    "${copilot_verify_resume}"
copilot_verify_case no-agent-session ok \
    "${copilot_verify_start}" "${copilot_verify_prompt}" \
    "${copilot_verify_resume}" "${copilot_verify_prompt}"
copilot_verify_case resumed-without-agent \
    "without selecting the worker agent 'rhyolite:repo-review-worker' again (recorded: 'none')" \
    "${copilot_verify_start}" "${copilot_verify_worker}" "${copilot_verify_prompt}" \
    "${copilot_verify_resume}" "${copilot_verify_prompt}"
copilot_verify_case resumed-with-other-agent \
    "(recorded: 'rhyolite:repo-research-worker')" \
    "${copilot_verify_start}" "${copilot_verify_worker}" "${copilot_verify_prompt}" \
    "${copilot_verify_resume}" "${copilot_verify_other}" "${copilot_verify_prompt}"
rm -rf -- "${copilot_verify_root}"
for copilot_v8_bad_name in \
    "-n ${worker_session_name}" \
    "--name=${worker_session_name}" \
    '--name'; do
    read -r -a copilot_v8_source_argv <<< \
        "--session-id ${copilot_v8_session} ${copilot_v8_bad_name}"
    if rhyolite_harness_invoke harness_worker_continuation_argv \
        copilot_v8_continuation_argv copilot_v8_source_argv; then
        fail "Copilot continuation argv accepted a session name: ${copilot_v8_bad_name}"
    fi
done
copilot_v8_source_argv=(-C /tmp/session --model claude-opus-5.5)
if rhyolite_harness_invoke harness_worker_continuation_argv \
    copilot_v8_continuation_argv copilot_v8_source_argv; then
    fail 'Copilot continuation argv accepted an argv without a session.'
fi
copilot_v8_source_argv=(--session-id "${copilot_v8_session}" --session-id "${copilot_v8_session}")
if rhyolite_harness_invoke harness_worker_continuation_argv \
    copilot_v8_continuation_argv copilot_v8_source_argv; then
    fail 'Copilot continuation argv accepted two sessions.'
fi
for secure_research_runner_fragment in \
    'local research_normalized_output="${research_runtime_root}/research-output.normalized"' \
    'local research_accepted_candidate="${research_runtime_root}/accepted-dossier.txt"' \
    '--accepted-candidate "${research_accepted_candidate}"' \
    '0:reply-verified)' \
    '3:accepted-candidate)' \
    'local research_raw_output="${research_runtime_root}/research-output.raw"' \
    'local research_raw_error="${research_runtime_root}/research-errors.raw"' \
    'local research_raw_transcript="${research_runtime_root}/research-session.raw"' \
    'persist_sanitized_research_runtime_artifacts' \
    'lines = dossier[:-1].split("\n")' \
    '("\x85", "U+0085")' \
    '("\u2028", "U+2028")' \
    '("\u2029", "U+2029")' \
    'if claim_entry_count > 100:' \
    'LatestNetworkSummaryObservationSequence' \
    'SubmissionCandidateIncluded") is False' \
    'research network summary Requests.SuccessfulPublicResponses' \
    'research HTTP response event WireBytes' \
    'research retrieval event Status' \
    'maximum=event_count' \
    'sequence != previous_sequence + 1' \
    'must use exactly one justified None identified:'; do
    assert_contains \
        "${RUNNER}" \
        "${secure_research_runner_fragment}" \
        'Secure research-output runner contract'
done
assert_not_contains \
    "${RUNNER}" \
    'local research_raw_output="${RESEARCH_DIRECTORY}/research-output.raw"' \
    'Persistent research raw-output path'
assert_not_contains \
    "${RUNNER}" \
    'lines = dossier.splitlines()' \
    'Permissive research dossier line parsing'
assert_not_contains \
    "${RUNNER}" \
    'int(requests.get(' \
    'Coercive downstream research-summary integer parsing'
assert_not_contains \
    "${RUNNER}" \
    'print(int(value.get("ToolCalls", {}).get("Capabilities", 0)))' \
    'Coercive research-capability summary parsing'
python3 - "${RUNNER}" <<'PY' ||
import pathlib
import sys

runner = pathlib.Path(sys.argv[1]).read_text(encoding="utf-8")
declaration = runner.index(
    'local research_raw_output="${research_runtime_root}/research-output.raw"'
)
cleanup_binding = runner.index(
    'RESEARCH_BROKER_RUNTIME_TO_CLEAN="${research_runtime_root}"',
    declaration,
)
exit_trap = runner.index("        trap '", cleanup_binding)
raw_creation = runner.index(': > "${research_raw_output}"', exit_trap)
if not declaration < cleanup_binding < exit_trap < raw_creation:
    raise SystemExit(
        "research raw-output cleanup trap is not armed before file creation"
    )
PY
    fail 'Research raw-output cleanup is not crash-safe from file creation onward.'

for path_isolation_fragment in \
    'canonicalize_directory_path "${report_repair_workdir}"' \
    'canonicalize_directory_path "${report_repair_runtime_home}"' \
    'require_outside_git_repository "${report_repair_workdir}"' \
    'require_outside_git_repository "${report_repair_runtime_home}"' \
    'directory_contains_physical "${RUN_WORKSPACE}" "${report_repair_workdir}"' \
    'directory_contains_physical "${RUN_RESULTS}" "${report_repair_workdir}"' \
    'directory_contains_physical "${RUN_WORKSPACE}" "${report_repair_runtime_home}"' \
    'directory_contains_physical "${RUN_RESULTS}" "${report_repair_runtime_home}"'; do
    assert_contains \
        "${RUNNER}" \
        "${path_isolation_fragment}" \
        'Report-repair runtime path isolation'
done
# Each fragment is located inside run_report_repair itself, so the same
# calls elsewhere in the runner cannot satisfy or break this ordering check.
repair_fragment_line() {
    REPAIR_FRAGMENT="$1" awk '
        /^run_report_repair\(\) \{$/ { inside = 1 }
        inside && index($0, ENVIRON["REPAIR_FRAGMENT"]) { print NR; exit }
        inside && /^\}$/ { exit }
    ' "${RUNNER}"
}
repair_path_validation_line="$(
    repair_fragment_line \
        'directory_contains_physical "${RUN_RESULTS}" "${report_repair_runtime_home}"'
)"
repair_home_preparation_line="$(
    repair_fragment_line \
        '! rhyolite_harness_invoke harness_prepare_worker_home \'
)"
repair_environment_application_line="$(
    repair_fragment_line 'env "${repair_environment[@]}" \'
)"
repair_timeout_invocation_line="$(
    repair_fragment_line 'timeout --signal=TERM --kill-after=30s \'
)"
repair_worker_invocation_line="$(
    repair_fragment_line '"${HARNESS_CLI_NAME}" "${repair_arguments[@]}" \'
)"
[[ "${repair_path_validation_line}" =~ ^[0-9]+$ &&
    "${repair_home_preparation_line}" =~ ^[0-9]+$ &&
    "${repair_environment_application_line}" =~ ^[0-9]+$ &&
    "${repair_timeout_invocation_line}" =~ ^[0-9]+$ &&
    "${repair_worker_invocation_line}" =~ ^[0-9]+$ &&
    repair_path_validation_line -lt repair_home_preparation_line &&
    repair_home_preparation_line -lt repair_environment_application_line &&
    repair_environment_application_line -lt repair_timeout_invocation_line &&
    repair_timeout_invocation_line -lt repair_worker_invocation_line ]] ||
    fail 'Report-repair path isolation and environment application no longer precede timeout and worker invocation.'

if harness_report_repair_argv \
    'bad[destination]' \
    "${repair_workdir}" \
    "${repair_session_name}" \
    "${repair_session_id}" \
    gpt-5.6-sol \
    max \
    long_context \
    "${authentication_variables_csv}" \
    "${repair_transcript}" >/dev/null 2>&1; then
    fail 'Copilot report-repair argv accepted an unsafe array destination.'
fi
printf 'not empty\n' > "${repair_workdir}/forbidden"
if harness_report_repair_argv \
    repair_arguments \
    "${repair_workdir}" \
    "${repair_session_name}" \
    "${repair_session_id}" \
    gpt-5.6-sol \
    max \
    long_context \
    "${authentication_variables_csv}" \
    "${repair_transcript}" >/dev/null 2>&1; then
    fail 'Copilot report-repair argv accepted a nonempty working directory.'
fi
rm -f -- "${repair_workdir}/forbidden"
if harness_report_repair_argv \
    repair_arguments \
    "${repair_workdir}" \
    "${repair_session_name}" \
    "${repair_session_id}" \
    gpt-5.6-sol \
    max \
    long_context \
    'COPILOT_GITHUB_TOKEN,unsafe-name!' \
    "${repair_transcript}" >/dev/null 2>&1; then
    fail 'Copilot report-repair argv accepted an invalid protected-name list.'
fi

source_copilot_home="${fixture_root}/source-copilot-home"
runtime_home="${fixture_root}/runtime-copilot-home"
repair_runtime_home="${fixture_root}/runtime-copilot-report-repair"
agent_state="${fixture_root}/agent-state"
mkdir -m 700 -- \
    "${source_copilot_home}" \
    "${runtime_home}" \
    "${repair_runtime_home}"
cat > "${source_copilot_home}/config.json" <<'EOF'
{
  "lastLoggedInUser": "fixture-user",
  "copilotTokens": {
    "fixture-user": "bridge-secret"
  },
  "unrelatedSetting": "must-not-bridge"
}
EOF
chmod 600 -- "${source_copilot_home}/config.json"
COPILOT_HOME="${source_copilot_home}"
COPILOT_AUTH_BRIDGE_INITIALIZED=0
COPILOT_AUTH_BRIDGE_HAS_PLAINTEXT=0
COPILOT_AUTH_BRIDGE_JSON='{}'
prepare_run_output="${fixture_root}/prepare-run.stdout"
harness_prepare_run > "${prepare_run_output}" ||
    fail 'Copilot adapter could not prepare the authentication bridge.'
assert_contains \
    "${prepare_run_output}" \
    'Copilot authentication will be verified' \
    'Copilot run preparation'
cat > "${source_copilot_home}/config.json" <<'EOF'
{
  "lastLoggedInUser": "must-not-be-reread",
  "copilotTokens": {
    "must-not-be-reread": "replacement-secret"
  }
}
EOF
prepare_run_second_output="${fixture_root}/prepare-run-second.stdout"
harness_prepare_run > "${prepare_run_second_output}" ||
    fail 'Repeated Copilot run preparation unexpectedly failed.'
[[ ! -s "${prepare_run_second_output}" ]] ||
    fail 'Repeated Copilot run preparation was not silent.'
[[ "${COPILOT_AUTH_BRIDGE_JSON}" == *'"fixture-user"'* &&
    "${COPILOT_AUTH_BRIDGE_JSON}" != *'must-not-be-reread'* ]] ||
    fail 'Repeated Copilot run preparation reread mutable source config.'
harness_prepare_worker_home "${runtime_home}" max long_context ||
    fail 'Copilot adapter could not prepare the worker home.'
[[ "$(stat -c '%a' "${runtime_home}")" == 700 ]] ||
    fail 'Copilot runtime home is not mode 700.'
for private_file in \
    "${runtime_home}/settings.json" \
    "${runtime_home}/config.json"; do
    [[ "$(stat -c '%a' "${private_file}")" == 600 ]] ||
        fail "Copilot runtime file is not mode 600: ${private_file}"
done
assert_contains \
    "${runtime_home}/settings.json" \
    '"storeTokenPlaintext": true' \
    'Copilot plaintext-token bridge setting'
assert_contains \
    "${runtime_home}/settings.json" \
    '"disableAllHooks": true' \
    'Copilot hook isolation setting'
assert_contains \
    "${runtime_home}/settings.json" \
    '"defaultLocalOnly": true' \
    'Copilot local-only agent setting'
assert_contains \
    "${runtime_home}/config.json" \
    '"lastLoggedInUser":"fixture-user"' \
    'Copilot login metadata bridge'
assert_contains \
    "${runtime_home}/config.json" \
    '"copilotTokens":{"fixture-user":"bridge-secret"}' \
    'Copilot plaintext-token bridge'
assert_not_contains \
    "${runtime_home}/config.json" \
    'must-not-bridge' \
    'Copilot auth bridge allowlist'
harness_prepare_worker_home \
    "${repair_runtime_home}" max long_context report-repair ||
    fail 'Copilot adapter could not prepare the report-repair home.'
for private_file in \
    "${repair_runtime_home}/settings.json" \
    "${repair_runtime_home}/config.json"; do
    [[ "$(stat -c '%a' "${private_file}")" == 600 ]] ||
        fail "Copilot report-repair runtime file is not mode 600: ${private_file}"
done
assert_contains \
    "${repair_runtime_home}/settings.json" \
    '"disableAllHooks": true' \
    'Copilot report-repair hook isolation'
assert_contains \
    "${repair_runtime_home}/settings.json" \
    '"memory": false' \
    'Copilot report-repair memory isolation'
assert_contains \
    "${repair_runtime_home}/settings.json" \
    '"autoConnect": false' \
    'Copilot report-repair IDE isolation'
for continue_settings in "${runtime_home}/settings.json" "${repair_runtime_home}/settings.json"; do
    assert_contains \
        "${continue_settings}" \
        '"continueOnAutoMode": false' \
        'Copilot children never switch to auto mode on a rate limit'
done
assert_not_contains \
    "${repair_runtime_home}/settings.json" \
    '"subagents"' \
    'Copilot report-repair subagent isolation'
assert_not_contains \
    "${repair_runtime_home}/settings.json" \
    '"customAgents"' \
    'Copilot report-repair custom-agent isolation'
assert_contains \
    "${repair_runtime_home}/config.json" \
    '"copilotTokens":{"fixture-user":"bridge-secret"}' \
    'Copilot report-repair narrow authentication bridge'
# A continuation resumes the review worker's own session, so its post-exit
# verification returns to the review runtime home even after a report-repair
# child prepared its own; the removed repair home would skip the check.
[[ "${COPILOT_RUNTIME_HOME}" == "${repair_runtime_home}" ]] ||
    fail 'The Copilot report-repair home did not become the current runtime home.'
copilot_repair_continuation_argv=()
rhyolite_harness_invoke harness_worker_continuation_argv \
    copilot_repair_continuation_argv expected_worker_arguments ||
    fail "Copilot continuation argv failed after report repair: ${RHYOLITE_HARNESS_ERROR_DETAIL}"
[[ "${COPILOT_RUNTIME_HOME}" == "${runtime_home}" ]] ||
    fail 'A Copilot continuation did not return to the review runtime home after report repair.'
[[ ! -e "${runtime_home}/session-state" ]] ||
    fail 'The Copilot review runtime home already holds session state.'
mkdir -p -- "${runtime_home}/session-state/repair-continuation"
printf '%s\n' \
    '{"type":"session.start","data":{"sessionId":"s"}}' \
    '{"type":"subagent.selected","data":{"agentName":"rhyolite:repo-review-worker"}}' \
    '{"type":"user.message","data":{"content":"request"}}' \
    '{"type":"session.resume","data":{"selectedModel":"claude-opus-5.5"}}' \
    '{"type":"user.message","data":{"content":"request"}}' \
    > "${runtime_home}/session-state/repair-continuation/events.jsonl"
if rhyolite_harness_invoke harness_verify_isolation /dev/null; then
    fail 'Copilot accepted a resumed turn without the worker agent after report repair.'
fi
rm -rf -- "${runtime_home}/session-state"
invalid_phase_home="${fixture_root}/runtime-copilot-invalid-phase"
mkdir -m 700 -- "${invalid_phase_home}"
if harness_prepare_worker_home \
    "${invalid_phase_home}" max long_context unsupported \
    >/dev/null 2>&1; then
    fail 'Copilot adapter accepted an unsupported runtime-home phase.'
fi
[[ -z "$(find "${invalid_phase_home}" -mindepth 1 -print -quit)" ]] ||
    fail 'Unsupported Copilot runtime-home phase wrote configuration.'

metadata_copilot_home="${fixture_root}/metadata-copilot-home"
metadata_runtime_home="${fixture_root}/metadata-runtime-home"
mkdir -m 700 -- "${metadata_copilot_home}" "${metadata_runtime_home}"
cat > "${metadata_copilot_home}/config.json" <<'EOF'
{
  "lastLoggedInUser": "metadata-only-user",
  "unrelatedSetting": "must-not-bridge"
}
EOF
chmod 600 -- "${metadata_copilot_home}/config.json"
COPILOT_HOME="${metadata_copilot_home}"
COPILOT_AUTH_BRIDGE_INITIALIZED=0
COPILOT_AUTH_BRIDGE_HAS_PLAINTEXT=0
COPILOT_AUTH_BRIDGE_JSON='{}'
harness_prepare_run >/dev/null ||
    fail 'Copilot adapter could not prepare metadata-only authentication.'
harness_prepare_worker_home \
    "${metadata_runtime_home}" max long_context ||
    fail 'Copilot adapter could not prepare a metadata-only worker home.'
assert_not_contains \
    "${metadata_runtime_home}/settings.json" \
    'storeTokenPlaintext' \
    'Copilot metadata-only settings'
assert_contains \
    "${metadata_runtime_home}/config.json" \
    '"lastLoggedInUser":"metadata-only-user"' \
    'Copilot metadata-only bridge'
harness_sanitize_runtime_home "${metadata_runtime_home}" ||
    fail 'Copilot adapter could not clean the metadata-only runtime home.'

# Copilot CLI 1.0.110 stores plaintext login tokens under "authTokens" rather
# than "copilotTokens"; the bridge must forward that key and switch the child
# to plaintext-token mode, or the child falls back to the slow GitHub CLI
# token lookup and fails to load models.
auth_tokens_copilot_home="${fixture_root}/auth-tokens-copilot-home"
auth_tokens_runtime_home="${fixture_root}/auth-tokens-runtime-home"
mkdir -m 700 -- "${auth_tokens_copilot_home}" "${auth_tokens_runtime_home}"
cat > "${auth_tokens_copilot_home}/config.json" <<'EOF'
// User settings belong in settings.json.
// This file is managed automatically.
{
  "lastLoggedInUser": "auth-tokens-user",
  "loggedInUsers": ["auth-tokens-user"],
  "authTokens": {
    "https://github.com:auth-tokens-user": {
      "token": "auth-tokens-bridge-secret"
    }
  },
  "copilotTokens": {},
  "recentModelIds": ["must-not-bridge-model"],
  "unrelatedSetting": "must-not-bridge"
}
EOF
chmod 600 -- "${auth_tokens_copilot_home}/config.json"
COPILOT_HOME="${auth_tokens_copilot_home}"
COPILOT_AUTH_BRIDGE_INITIALIZED=0
COPILOT_AUTH_BRIDGE_HAS_PLAINTEXT=0
COPILOT_AUTH_BRIDGE_JSON='{}'
harness_prepare_run >/dev/null ||
    fail 'Copilot adapter could not prepare authTokens authentication.'
[[ "${COPILOT_AUTH_BRIDGE_HAS_PLAINTEXT}" == 1 ]] ||
    fail 'Copilot adapter did not detect plaintext tokens under authTokens.'
harness_prepare_worker_home     "${auth_tokens_runtime_home}" max long_context ||
    fail 'Copilot adapter could not prepare an authTokens worker home.'
assert_contains     "${auth_tokens_runtime_home}/settings.json"     '"storeTokenPlaintext": true'     'Copilot authTokens plaintext-token setting'
assert_contains     "${auth_tokens_runtime_home}/config.json"     '"authTokens":{"https://github.com:auth-tokens-user":{"token":"auth-tokens-bridge-secret"}}'     'Copilot authTokens bridge'
assert_contains     "${auth_tokens_runtime_home}/config.json"     '"lastLoggedInUser":"auth-tokens-user"'     'Copilot authTokens login metadata bridge'
assert_not_contains     "${auth_tokens_runtime_home}/config.json"     'must-not-bridge'     'Copilot authTokens bridge allowlist'
harness_sanitize_runtime_home "${auth_tokens_runtime_home}" ||
    fail 'Copilot adapter could not clean the authTokens runtime home.'
[[ ! -e "${auth_tokens_runtime_home}" ]] ||
    fail 'Copilot authTokens runtime home survived sanitization.'

assert_fail_soft_auth_config() {
    local name="$1"
    local fixture_mode="$2"
    local fixture_value="${3-}"
    local case_home="${fixture_root}/auth-fail-soft-${name}-home"
    local case_runtime="${fixture_root}/auth-fail-soft-${name}-runtime"
    local case_output="${fixture_root}/auth-fail-soft-${name}.stdout"
    local case_config="${case_home}/config.json"

    mkdir -m 700 -- "${case_home}" "${case_runtime}"
    case "${fixture_mode}" in
        text)
            printf '%s\n' "${fixture_value}" > "${case_config}"
            ;;
        invalid-utf8)
            printf '\377\376\375\n' > "${case_config}"
            ;;
        unreadable)
            printf '%s\n' "${fixture_value}" > "${case_config}"
            chmod 000 -- "${case_config}"
            ;;
        *)
            fail "Unknown fail-soft auth fixture mode: ${fixture_mode}"
            ;;
    esac

    COPILOT_HOME="${case_home}"
    COPILOT_AUTH_BRIDGE_INITIALIZED=0
    COPILOT_AUTH_BRIDGE_HAS_PLAINTEXT=0
    COPILOT_AUTH_BRIDGE_JSON='{}'
    harness_prepare_run > "${case_output}" ||
        fail "Copilot adapter rejected fail-soft auth fixture: ${name}"
    [[ "${COPILOT_AUTH_BRIDGE_INITIALIZED}" -eq 1 &&
        "${COPILOT_AUTH_BRIDGE_HAS_PLAINTEXT}" -eq 0 &&
        "${COPILOT_AUTH_BRIDGE_JSON}" == '{}' ]] ||
        fail "Copilot fail-soft auth state is invalid: ${name}"
    assert_contains \
        "${case_output}" \
        'Copilot authentication will be verified' \
        "Copilot fail-soft auth output ${name}"

    if [[ -e "${case_config}" ]]; then
        chmod 600 -- "${case_config}" 2>/dev/null || true
    fi
    harness_prepare_worker_home "${case_runtime}" max long_context ||
        fail "Copilot fail-soft worker home failed: ${name}"
    assert_not_contains \
        "${case_runtime}/settings.json" \
        'storeTokenPlaintext' \
        "Copilot fail-soft settings ${name}"
    assert_contains \
        "${case_runtime}/config.json" \
        '{}' \
        "Copilot fail-soft config ${name}"
    assert_not_contains \
        "${case_runtime}/config.json" \
        'must-not-cross' \
        "Copilot fail-soft bridge ${name}"
    harness_sanitize_runtime_home "${case_runtime}" ||
        fail "Copilot fail-soft cleanup failed: ${name}"
}

assert_fail_soft_auth_config null text 'null'
assert_fail_soft_auth_config array text '[]'
assert_fail_soft_auth_config string text '"not-an-object"'
assert_fail_soft_auth_config malformed text '{'
assert_fail_soft_auth_config invalid-utf8 invalid-utf8
assert_fail_soft_auth_config \
    unreadable \
    unreadable \
    '{"lastLoggedInUser":"must-not-cross"}'
unset COPILOT_HOME

declare -a worker_environment=()
COPILOT_RUNTIME_HOME="${runtime_home}"
harness_worker_env worker_environment
expected_worker_environment=(
    -u COPILOT_ALLOW_ALL
    -u COPILOT_SKILLS_DIRS
    -u COPILOT_CUSTOM_INSTRUCTIONS_DIRS
    -u COPILOT_DYNAMIC_RETRIEVAL_SKILLS
    -u COPILOT_EMBEDDING_ONLY_SKILLS
    "COPILOT_HOME=${runtime_home}"
)
worker_environment_vector="${fixture_root}/worker-environment.vector"
expected_worker_environment_vector="${fixture_root}/worker-environment-expected.vector"
printf '%s\0' "${worker_environment[@]}" > "${worker_environment_vector}"
printf '%s\0' \
    "${expected_worker_environment[@]}" \
    > "${expected_worker_environment_vector}"
cmp -s \
    "${expected_worker_environment_vector}" \
    "${worker_environment_vector}" ||
    fail 'Copilot worker environment changed from the I1a baseline.'

repair_environment_vector="${fixture_root}/report-repair-environment.vector"
repair_reference_environment_vector="${fixture_root}/report-repair-reference-environment.vector"
repair_process_bin="${fixture_root}/report-repair-process-bin"
repair_process_capture="${fixture_root}/report-repair-process-capture"
repair_parent_home="${fixture_root}/report-repair-parent-home"
repair_parent_config="${fixture_root}/report-repair-parent-config"
repair_parent_cache="${fixture_root}/report-repair-parent-cache"
repair_parent_data="${fixture_root}/report-repair-parent-data"
repair_parent_state="${fixture_root}/report-repair-parent-state"
repair_fake_auth='fixture-report-repair-auth-value-must-not-enter-argv'
repair_fake_provider='fixture-report-repair-provider-value-must-not-enter-argv'
repair_expected_loader="$(command -v copilot)"
mkdir -p -- \
    "${repair_process_bin}" \
    "${repair_process_capture}" \
    "${repair_parent_home}" \
    "${repair_parent_config}" \
    "${repair_parent_cache}" \
    "${repair_parent_data}" \
    "${repair_parent_state}"
cat > "${repair_process_bin}/timeout" <<'REPAIR_PROCESS_PROBE'
#!/usr/bin/env bash
set -euo pipefail

: "${RHYOLITE_REPAIR_PROCESS_CAPTURE:?}"
tr '\0' '\n' < "/proc/$$/cmdline" \
    > "${RHYOLITE_REPAIR_PROCESS_CAPTURE}/cmdline.txt"
env | LC_ALL=C sort \
    > "${RHYOLITE_REPAIR_PROCESS_CAPTURE}/environment.txt"
command -v copilot \
    > "${RHYOLITE_REPAIR_PROCESS_CAPTURE}/copilot-loader.txt"
REPAIR_PROCESS_PROBE
chmod +x "${repair_process_bin}/timeout"
(
    export HOME="${repair_parent_home}"
    export XDG_CONFIG_HOME="${repair_parent_config}"
    export XDG_CACHE_HOME="${repair_parent_cache}"
    export XDG_DATA_HOME="${repair_parent_data}"
    export XDG_STATE_HOME="${repair_parent_state}"
    export COPILOT_HOME="${source_copilot_home}"
    export COPILOT_GITHUB_TOKEN="${repair_fake_auth}"
    export COPILOT_PROVIDER_API_KEY="${repair_fake_provider}"
    export COPILOT_OFFLINE=true
    export COPILOT_ALLOW_ALL=true
    export COPILOT_SKILLS_DIRS='/forbidden/skills'
    export COPILOT_CUSTOM_INSTRUCTIONS_DIRS='/forbidden/instructions'
    export COPILOT_DYNAMIC_RETRIEVAL_SKILLS=true
    export COPILOT_EMBEDDING_ONLY_SKILLS=true
    export RHYOLITE_REPAIR_PROCESS_CAPTURE="${repair_process_capture}"
    declare -a repair_environment=()
    declare -a reference_environment=()
    original_runtime_home="${COPILOT_RUNTIME_HOME}"
    COPILOT_RUNTIME_HOME="${repair_runtime_home}"
    harness_worker_env reference_environment
    COPILOT_RUNTIME_HOME="${original_runtime_home}"
    harness_report_repair_env \
        repair_environment "${repair_runtime_home}"
    printf '%s\0' "${repair_environment[@]}" \
        > "${repair_environment_vector}"
    printf '%s\0' "${reference_environment[@]}" \
        > "${repair_reference_environment_vector}"
    env "${repair_environment[@]}" \
        "${repair_process_bin}/timeout" \
        --signal=TERM --kill-after=30s 60s copilot repair
)
expected_repair_environment=(
    -u COPILOT_ALLOW_ALL
    -u COPILOT_SKILLS_DIRS
    -u COPILOT_CUSTOM_INSTRUCTIONS_DIRS
    -u COPILOT_DYNAMIC_RETRIEVAL_SKILLS
    -u COPILOT_EMBEDDING_ONLY_SKILLS
    "COPILOT_HOME=${repair_runtime_home}"
)
expected_repair_environment_vector="${fixture_root}/report-repair-environment-expected.vector"
printf '%s\0' \
    "${expected_repair_environment[@]}" \
    > "${expected_repair_environment_vector}"
cmp -s \
    "${expected_repair_environment_vector}" \
    "${repair_environment_vector}" ||
    fail 'Copilot report-repair environment diverged from normal worker clearing semantics.'
cmp -s \
    "${repair_reference_environment_vector}" \
    "${repair_environment_vector}" ||
    fail 'Copilot report-repair and normal worker environment vectors differ.'
for secret_value in \
    "${repair_fake_auth}" \
    "${repair_fake_provider}"; do
    for nonsecret_vector in \
        "${repair_arguments_vector}" \
        "${repair_environment_vector}" \
        "${repair_process_capture}/cmdline.txt"; do
        assert_not_contains \
            "${nonsecret_vector}" \
            "${secret_value}" \
            'Report-repair process argv secret safety'
    done
done
for inherited_environment_line in \
    "HOME=${repair_parent_home}" \
    "XDG_CONFIG_HOME=${repair_parent_config}" \
    "XDG_CACHE_HOME=${repair_parent_cache}" \
    "XDG_DATA_HOME=${repair_parent_data}" \
    "XDG_STATE_HOME=${repair_parent_state}" \
    "COPILOT_HOME=${repair_runtime_home}" \
    "COPILOT_GITHUB_TOKEN=${repair_fake_auth}" \
    "COPILOT_PROVIDER_API_KEY=${repair_fake_provider}" \
    'COPILOT_OFFLINE=true'; do
    assert_contains \
        "${repair_process_capture}/environment.txt" \
        "${inherited_environment_line}" \
        'Report-repair inherited environment'
done
for cleared_environment_name in \
    COPILOT_ALLOW_ALL \
    COPILOT_SKILLS_DIRS \
    COPILOT_CUSTOM_INSTRUCTIONS_DIRS \
    COPILOT_DYNAMIC_RETRIEVAL_SKILLS \
    COPILOT_EMBEDDING_ONLY_SKILLS; do
    assert_not_contains \
        "${repair_process_capture}/environment.txt" \
        "${cleared_environment_name}=" \
        'Report-repair environment clearing'
done
assert_equal \
    "${repair_expected_loader}" \
    "$(tr -d '\r\n' < "${repair_process_capture}/copilot-loader.txt")" \
    'Report-repair inherited Copilot loader'

rendered_request="${fixture_root}/rendered-request.txt"
harness_render_request \
    "${PROMPT}" \
    "${rendered_request}" \
    'https://github.com/octocat/Hello-World' \
    "${worker_session_root}/source" \
    '7fd1a60b01f91b314f59955a4e4d4e80d8edf11d' \
    '2026-10-01' \
    '2026-04-01' \
    0 \
    '' \
    '' \
    '1 - Core repository review' \
    "${fixture_root}/worker-result" \
    'TRUSTED FIXTURE METADATA' \
    'PUBLIC RESEARCH DISABLED' \
    'PROVENANCE DISABLED' \
    'disabled' \
    'disabled' \
    'RESEARCH TRANSPORT DISABLED' ||
    fail 'Copilot adapter could not render the worker request.'
for expected_request_line in \
    'Repository source: https://github.com/octocat/Hello-World' \
    "Read-only source snapshot: ${worker_session_root}/source" \
    'Exact commit to review: 7fd1a60b01f91b314f59955a4e4d4e80d8edf11d' \
    'Review date: 2026-10-01' \
    'Recent-prior-art window: 2026-04-01 through 2026-10-01' \
    'Provenance lookback months: disabled' \
    'Provenance start date: disabled' \
    'Selected scope: 1 - Core repository review' \
    'TRUSTED FIXTURE METADATA' \
    'PUBLIC RESEARCH DISABLED' \
    'PROVENANCE DISABLED' \
    'RESEARCH TRANSPORT DISABLED' \
    'Outside mandatory ASSESSMENT sections' \
    'may carry their own confidence and evidence basis as appropriate.' \
    'Inside each mandatory ASSESSMENT section' \
    'Do not emit confidence per category' \
    'exactly one separate non-empty' \
    'assessment section has exactly one valid `Confidence:`' \
    'exactly one overall level' \
    'lowest applicable level' \
    'separate `Evidence basis:` field' \
    'Confidence: Medium' \
    'Evidence basis: Counts are directly observed; adoption interpretation remains inferential.'; do
    assert_contains \
        "${rendered_request}" \
        "${expected_request_line}" \
        'Copilot request rendering'
done
assert_not_contains \
    "${rendered_request}" \
    'Confidence: High for' \
    'Copilot request rendering'
assert_not_contains \
    "${rendered_request}" \
    '{{' \
    'Copilot request rendering'

mkdir -p -- \
    "${runtime_home}/session-state/mock-session" \
    "${runtime_home}/session-store" \
    "${runtime_home}/other-state"
printf '{"status":"saved"}\n' \
    > "${runtime_home}/session-state/mock-session/state.json"
printf 'mock-session-database\n' \
    > "${runtime_home}/session-store/sessions.db"
printf 'must-not-persist bridge-secret\n' \
    > "${runtime_home}/other-state/secret.txt"
harness_persist_agent_state \
    "${runtime_home}" "${agent_state}" max long_context ||
    fail 'Copilot adapter could not persist allowlisted agent state.'
persisted_home="${agent_state}/copilot-home"
[[ -f "${persisted_home}/session-state/mock-session/state.json" &&
    -f "${persisted_home}/session-store/sessions.db" ]] ||
    fail 'Copilot adapter omitted allowlisted session state.'
[[ ! -e "${persisted_home}/other-state" ]] ||
    fail 'Copilot adapter persisted non-allowlisted runtime state.'
assert_not_contains \
    "${persisted_home}/settings.json" \
    'storeTokenPlaintext' \
    'Persisted Copilot settings'
assert_not_contains \
    "${persisted_home}/config.json" \
    'bridge-secret' \
    'Persisted Copilot config'
if grep -RFl -- 'bridge-secret' "${persisted_home}" >/dev/null; then
    fail 'Persisted Copilot state contains authentication bridge data.'
fi
while IFS= read -r persisted_path; do
    if [[ -d "${persisted_path}" ]]; then
        [[ "$(stat -c '%a' "${persisted_path}")" == 700 ]] ||
            fail "Persisted Copilot directory is not mode 700: ${persisted_path}"
    else
        [[ "$(stat -c '%a' "${persisted_path}")" == 600 ]] ||
            fail "Persisted Copilot file is not mode 600: ${persisted_path}"
    fi
done < <(find "${persisted_home}" -print)

# shellcheck source=../plugins/rhyolite/skills/readonly-repository-review/scripts/review-output.sh
source "${OUTPUT_HELPER}"
fallback_timeline="${fixture_root}/fallback-timeline.txt"
fallback_transcript="${fixture_root}/fallback-transcript.md"
fallback_final_message="${fixture_root}/fallback-final-message.txt"
fallback_report="${fixture_root}/fallback-report.txt"
cat > "${fallback_timeline}" <<'EOF'
================================================================================
REPOSITORY REVIEW REPORT
Truncated standard output.
EOF
cat > "${fallback_transcript}" <<'EOF'
# Copilot session

### User

Return the canonical report.

### Copilot

An earlier response must not be selected.

### `view`

Tool output must not be selected as the assistant reply.

### Info

Informational transcript blocks must not be selected.

### Copilot

================================================================================
REPOSITORY REVIEW REPORT
Complete deterministic report recovered from the transcript.
### `view`
This real tool-shaped heading remains assistant report content in main mode.
### `view` — Failed
This real failed-tool heading remains assistant report content in main mode.
### task (Completed)
This real task-status heading remains assistant report content in main mode.
### Info
This information heading remains assistant report content in main mode.
### Alert 1
This internal assistant-report heading must remain part of the final response.
================================================================================

---

<sub>Generated by [GitHub Copilot CLI](https://github.com/features/copilot/cli)</sub>
EOF
fallback_main_reply="${fixture_root}/fallback-main-reply.txt"
copilot_extract_latest_assistant_reply \
    "${fallback_transcript}" > "${fallback_main_reply}" ||
    fail 'Copilot main reply extraction failed.'
for preserved_main_heading in \
    '### `view`' \
    '### `view` — Failed' \
    '### task (Completed)' \
    '### Info' \
    '### Alert 1' \
    '<sub>Generated by [GitHub Copilot CLI](https://github.com/features/copilot/cli)</sub>'; do
    assert_contains \
        "${fallback_main_reply}" \
        "${preserved_main_heading}" \
        'Copilot main extraction through EOF'
done
harness_extract_final_report \
    "${fallback_timeline}" \
    "${fallback_transcript}" \
    "${fallback_final_message}" \
    "${fallback_report}" ||
    fail 'Copilot transcript report fallback failed.'
assert_contains \
    "${fallback_report}" \
    'Complete deterministic report recovered from the transcript.' \
    'Copilot transcript report fallback'
report_has_closing_delimiter "${fallback_report}" ||
    fail 'Copilot transcript fallback report lost its closing delimiter.'
assert_contains \
    "${fallback_report}" \
    '### Alert 1' \
    'Copilot main extraction internal heading preservation'
for preserved_report_heading in \
    '### `view`' \
    '### `view` — Failed' \
    '### task (Completed)' \
    '### Info'; do
    assert_contains \
        "${fallback_report}" \
        "${preserved_report_heading}" \
        'Copilot main report heading preservation'
done
[[ ! -e "${fallback_final_message}" ]] ||
    fail 'Copilot transcript fallback left a temporary final-message file.'

repair_descriptor_stdout='{"ProtocolVersion":1,"Section":"OVERALL ASSESSMENT","Field":"Confidence:","Occurrence":1,"OriginalValueSha256":"aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa","ConservativeLevel":"Low"}'
repair_descriptor_transcript='{"ProtocolVersion":1,"Section":"OVERALL ASSESSMENT","Field":"Confidence:","Occurrence":1,"OriginalValueSha256":"bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb","ConservativeLevel":"Medium"}'
repair_timeline="${fixture_root}/repair-extraction-timeline.txt"
repair_extraction_transcript="${fixture_root}/repair-extraction-transcript.md"
repair_reply="${fixture_root}/repair-extraction-reply.json"
printf '%s\n' "${repair_descriptor_stdout}" > "${repair_timeline}"
cat > "${repair_extraction_transcript}" <<EOF
# Copilot report-repair session

### User

${repair_descriptor_stdout}

### Copilot

An earlier assistant response must not be selected.

### \`view\`

${repair_descriptor_stdout}

### Info

Tool and informational blocks are not assistant replies.

### Copilot

${repair_descriptor_transcript}

---

<sub>Generated by [GitHub Copilot CLI](https://github.com/features/copilot/cli)</sub>
EOF
harness_extract_report_repair \
    "${repair_timeline}" \
    "${repair_extraction_transcript}" \
    "${repair_reply}" ||
    fail 'Copilot report-repair stdout extraction failed.'
assert_equal \
    "${repair_descriptor_stdout}" \
    "$(cat -- "${repair_reply}")" \
    'Copilot report-repair stdout precedence'

printf '%s\n' 'sanitized non-descriptor worker output' \
    > "${repair_timeline}"
harness_extract_report_repair \
    "${repair_timeline}" \
    "${repair_extraction_transcript}" \
    "${repair_reply}" ||
    fail 'Copilot report-repair transcript fallback failed.'
assert_equal \
    "${repair_descriptor_transcript}" \
    "$(cat -- "${repair_reply}")" \
    'Copilot report-repair latest assistant reply'

repair_boundary_markers=(
    '### System'
    '### `view`'
    '### `view` — Failed'
    '### task (Completed)'
    '### Info'
    '### User'
)
for assistant_boundary in "${repair_boundary_markers[@]}"; do
    cat > "${repair_extraction_transcript}" <<EOF
# Copilot report-repair session

### Copilot

${repair_descriptor_transcript}

${assistant_boundary}

${repair_descriptor_stdout}
EOF
    harness_extract_report_repair \
        "${repair_timeline}" \
        "${repair_extraction_transcript}" \
        "${repair_reply}" ||
        fail "Copilot report-repair boundary extraction failed: ${assistant_boundary}"
    assert_equal \
        "${repair_descriptor_transcript}" \
        "$(cat -- "${repair_reply}")" \
        "Copilot report-repair assistant boundary ${assistant_boundary}"
done

for nonassistant_marker in "${repair_boundary_markers[@]}"; do
    cat > "${repair_extraction_transcript}" <<EOF
# Copilot report-repair session

${nonassistant_marker}

${repair_descriptor_stdout}
EOF
    set +e
    harness_extract_report_repair \
        "${repair_timeline}" \
        "${repair_extraction_transcript}" \
        "${repair_reply}" >/dev/null
    repair_extraction_status=$?
    set -e
    [[ "${repair_extraction_status}" -eq 42 ]] ||
        fail "Copilot non-assistant repair extraction returned ${repair_extraction_status}, expected 42: ${nonassistant_marker}"
    [[ ! -e "${repair_reply}" ]] ||
        fail "Copilot non-assistant repair extraction left a reply file: ${nonassistant_marker}"
    assert_equal \
        'Copilot report repair did not return a supported confidence-edit descriptor.' \
        "${RHYOLITE_HARNESS_ERROR_DETAIL}" \
        "Copilot report-repair missing descriptor detail ${nonassistant_marker}"
done

printf '%s\n%s\n' \
    'stdout prefix' \
    "${repair_descriptor_stdout}" > "${repair_timeline}"
printf '# Transcript without a Copilot assistant reply\n' \
    > "${repair_extraction_transcript}"
set +e
rhyolite_harness_invoke \
    harness_extract_report_repair \
    "${repair_timeline}" \
    "${repair_extraction_transcript}" \
    "${repair_reply}" >/dev/null
repair_invoke_status=$?
set -e
[[ "${repair_invoke_status}" -eq 1 &&
    "${RHYOLITE_HARNESS_LAST_STATUS}" -eq 42 ]] ||
    fail 'Guarded report-repair extraction did not preserve adapter status 42.'

missing_section_transcript="${fixture_root}/missing-section-transcript.md"
missing_section_temp="${fixture_root}/missing-section-final-message.txt"
missing_section_report="${fixture_root}/missing-section-report.txt"
printf '# Transcript without a final Copilot section\n' \
    > "${missing_section_transcript}"
set +e
harness_extract_final_report \
    "${fallback_timeline}" \
    "${missing_section_transcript}" \
    "${missing_section_temp}" \
    "${missing_section_report}" >/dev/null
missing_section_status=$?
set -e
[[ "${missing_section_status}" -eq 42 ]] ||
    fail "Copilot missing-section extraction returned ${missing_section_status}, expected 42."
[[ ! -e "${missing_section_temp}" ]] ||
    fail 'Copilot missing-section extraction left its temporary file.'
set +e
rhyolite_harness_invoke \
    harness_extract_final_report \
    "${fallback_timeline}" \
    "${missing_section_transcript}" \
    "${missing_section_temp}" \
    "${missing_section_report}" >/dev/null
missing_section_invoke_status=$?
set -e
[[ "${missing_section_invoke_status}" -eq 1 &&
    "${RHYOLITE_HARNESS_LAST_STATUS}" -eq 42 ]] ||
    fail 'Guarded harness invocation did not preserve the adapter status 42.'

isolation_fixture="${fixture_root}/copilot-events.txt"
printf 'Copilot adapter has no structured event isolation file.\n' \
    > "${isolation_fixture}"
isolation_before="$(sha256sum "${isolation_fixture}" | awk '{print $1}')"
harness_verify_isolation "${isolation_fixture}" ||
    fail 'Copilot isolation no-op unexpectedly failed.'
isolation_after="$(sha256sum "${isolation_fixture}" | awk '{print $1}')"
assert_equal \
    "${isolation_before}" \
    "${isolation_after}" \
    'Copilot isolation no-op'

for allow_all_value in true TRUE 1 yes YeS; do
    (
        COPILOT_ALLOW_ALL="${allow_all_value}"
        harness_allow_all_detected
    ) || fail "Copilot allow-all detection rejected: ${allow_all_value}"
done
for allow_all_value in false FALSE 0 no ''; do
    if (
        COPILOT_ALLOW_ALL="${allow_all_value}"
        harness_allow_all_detected
    ); then
        fail "Copilot allow-all detection accepted: ${allow_all_value}"
    fi
done
if (
    unset COPILOT_ALLOW_ALL
    harness_allow_all_detected
); then
    fail 'Copilot allow-all detection accepted an unset marker.'
fi

harness_sanitize_runtime_home "${runtime_home}" ||
    fail 'Copilot adapter could not remove the runtime home.'
[[ ! -e "${runtime_home}" ]] ||
    fail 'Copilot adapter left the runtime home after cleanup.'
harness_sanitize_runtime_home "${runtime_home}" ||
    fail 'Copilot runtime-home cleanup is not idempotent.'
harness_sanitize_runtime_home "${repair_runtime_home}" ||
    fail 'Copilot adapter could not remove the report-repair runtime home.'
[[ ! -e "${repair_runtime_home}" ]] ||
    fail 'Copilot adapter left the report-repair runtime home after cleanup.'
harness_sanitize_runtime_home "${repair_runtime_home}" ||
    fail 'Copilot report-repair runtime-home cleanup is not idempotent.'

for shim_root in "${AGENT_ROOT}" "${SKILL_ROOT}"; do
    while IFS= read -r shim_path; do
        if grep -F 'run-parallel-reviews.sh' "${shim_path}" |
            grep -Fvq -- '--harness copilot'; then
            fail "Runner shim omits explicit --harness copilot: ${shim_path}"
        fi
    done < <(
        find "${shim_root}" -type f -name '*.md' -print |
            LC_ALL=C sort |
            while IFS= read -r candidate; do
                grep -Fq 'run-parallel-reviews.sh' "${candidate}" &&
                    printf '%s\n' "${candidate}"
            done
    )
done

plan_workspace="${fixture_root}/plan-workspace"
plan_output="${fixture_root}/plan-output"
plan_default="${fixture_root}/plan-default.json"
plan_environment="${fixture_root}/plan-environment.json"
plan_explicit="${fixture_root}/plan-explicit.json"
plan_override="${fixture_root}/plan-override.json"
plan_timeout_one="${fixture_root}/plan-timeout-one.json"
plan_stderr="${fixture_root}/plan.stderr"
plan_mock_bin="${fixture_root}/plan-mock-bin"
mkdir -p -- "${plan_mock_bin}"
cat > "${plan_mock_bin}/date" <<'MOCK_PLAN_DATE'
#!/usr/bin/env bash
set -euo pipefail
case "$*" in
    '-u +%Y-%m-%dT%H:%M:%SZ')
        printf '2026-10-01T12:00:00Z\n'
        ;;
    '+%Y-%m-%d')
        printf '2026-10-01\n'
        ;;
    *)
        exec /usr/bin/date "$@"
        ;;
esac
MOCK_PLAN_DATE
cp -- "${REPOSITORY_DISCOVERY_CURL_FIXTURE}" \
    "${plan_mock_bin}/curl"
chmod +x "${plan_mock_bin}/date" "${plan_mock_bin}/curl"
plan_arguments=(
    --repo https://github.com/octocat/Hello-World
    --scope 1
    --workspace-root "${plan_workspace}"
    --output-root "${plan_output}"
    --non-interactive
    --no-open-html
    --plan-only
)

for hash_fragment in \
    'PlanSchemaVersion=%s' \
    'Harness=%s' \
    'ReasoningEffort=%s' \
    'Provider=%s' \
    'ReportRepairPolicy=%s'; do
    assert_contains \
        "${RUNNER}" \
        "${hash_fragment}" \
        'Harness identity approval-hash material'
done
assert_contains \
    "${RUNNER}" \
    '{"Mode":"isolated-confidence-edit","ProtocolVersion":1,"AttemptLimit":%s,"TimeoutSeconds":%s,"DeterministicNormalizations":["markdown-table-rows","confidence-level-delimiters","wrapped-field-labels"]}' \
    'Report-repair policy compact key order'
assert_contains \
    "${RUNNER}" \
    '"${REPORT_REPAIR_TIMEOUT_SECONDS}s"' \
    'Report-repair runtime uses the effective timeout bound'

env -u RHYOLITE_HARNESS -u RHYOLITE_LAUNCHER_HARNESS \
    PATH="${plan_mock_bin}:${PATH}" \
    "${RUNNER}" "${plan_arguments[@]}" \
    >"${plan_default}" 2>"${plan_stderr}" ||
    fail 'Marker-unset default Copilot plan-only invocation failed.'
[[ ! -s "${plan_stderr}" ]] ||
    fail 'Default Copilot plan-only invocation wrote stderr.'

RHYOLITE_HARNESS=copilot \
    env -u RHYOLITE_LAUNCHER_HARNESS \
    PATH="${plan_mock_bin}:${PATH}" \
    "${RUNNER}" "${plan_arguments[@]}" \
    >"${plan_environment}" 2>"${plan_stderr}" ||
    fail 'Marker-unset RHYOLITE_HARNESS=copilot plan-only invocation failed.'
[[ ! -s "${plan_stderr}" ]] ||
    fail 'Environment-selected Copilot plan-only invocation wrote stderr.'

env -u RHYOLITE_HARNESS -u RHYOLITE_LAUNCHER_HARNESS \
    PATH="${plan_mock_bin}:${PATH}" \
    "${RUNNER}" --harness copilot "${plan_arguments[@]}" \
    >"${plan_explicit}" 2>"${plan_stderr}" ||
    fail 'Marker-unset explicit Copilot plan-only invocation failed.'
[[ ! -s "${plan_stderr}" ]] ||
    fail 'Explicit Copilot plan-only invocation wrote stderr.'

env \
    RHYOLITE_HARNESS=bogus \
    RHYOLITE_LAUNCHER_HARNESS=copilot \
    PATH="${plan_mock_bin}:${PATH}" \
    "${RUNNER}" --harness copilot "${plan_arguments[@]}" \
    >"${plan_override}" 2>"${plan_stderr}" ||
    fail 'Explicit Copilot did not override RHYOLITE_HARNESS within matching launcher context.'
[[ ! -s "${plan_stderr}" ]] ||
    fail 'Explicit-over-environment Copilot launcher-context plan wrote stderr.'
env -u RHYOLITE_HARNESS -u RHYOLITE_LAUNCHER_HARNESS \
    PATH="${plan_mock_bin}:${PATH}" \
    "${RUNNER}" "${plan_arguments[@]}" \
    --timeout-minutes 1 \
    >"${plan_timeout_one}" 2>"${plan_stderr}" ||
    fail 'One-minute Copilot plan-only invocation failed.'
[[ ! -s "${plan_stderr}" ]] ||
    fail 'One-minute Copilot plan-only invocation wrote stderr.'
[[ ! -e "${plan_mock_bin}/curl.log" ]] ||
    fail 'Plan-only harness selection invoked repository transport discovery.'

python3 - \
    "${plan_default}" \
    "${plan_environment}" \
    "${plan_explicit}" \
    "${plan_override}" \
    "${plan_timeout_one}" <<'PY'
import json
import pathlib
import sys

plans = [json.loads(pathlib.Path(path).read_text(encoding="utf-8"))
         for path in sys.argv[1:5]]
timeout_one = json.loads(
    pathlib.Path(sys.argv[5]).read_text(encoding="utf-8")
)
for index, plan in enumerate(plans):
    if plan.get("SchemaVersion") != 5:
        raise SystemExit(f"plan {index} did not use harness-aware schema 5")
    if plan.get("Harness") != "copilot":
        raise SystemExit(f"plan {index} lost the selected harness")
    if plan.get("ReasoningEffort") != "max":
        raise SystemExit(f"plan {index} lost resolved reasoning effort")
    if plan.get("ContextTier") != "long_context":
        raise SystemExit(f"plan {index} lost resolved context tier")
    if plan.get("ReportRepairPolicy") != {
        "Mode": "isolated-confidence-edit",
        "ProtocolVersion": 1,
        "AttemptLimit": 1,
        "TimeoutSeconds": 300,
        "DeterministicNormalizations": ["markdown-table-rows", "confidence-level-delimiters", "wrapped-field-labels"],
    }:
        raise SystemExit(f"plan {index} changed the fixed report-repair policy")
    provider = plan.get("Provider")
    if not isinstance(provider, dict) or set(provider) != {
        "Id", "Host", "ForwardedEnvVarNames"
    }:
        raise SystemExit(f"plan {index} has invalid provider metadata")
    if (
        provider["Id"] != "github-copilot"
        or provider["Host"] != "managed-provider"
        or provider["ForwardedEnvVarNames"] != [
            "COPILOT_GITHUB_TOKEN",
            "GH_TOKEN",
            "GITHUB_TOKEN",
            "COPILOT_PROVIDER_API_KEY",
            "COPILOT_PROVIDER_BEARER_TOKEN",
            "ANTHROPIC_API_KEY",
            "AZURE_OPENAI_API_KEY",
            "OPENAI_API_KEY",
            "CAPI_HMAC_KEY",
            "COPILOT_HMAC_KEY",
            "GITHUB_COPILOT_API_TOKEN",
        ]
    ):
        raise SystemExit(f"plan {index} changed Copilot provider metadata")
    approval_hash = plan.get("ApprovalHash")
    if not isinstance(approval_hash, str) or len(approval_hash) != 64:
        raise SystemExit(f"plan {index} has an invalid ApprovalHash")
hashes = {plan["ApprovalHash"] for plan in plans}
if len(hashes) != 1:
    raise SystemExit("default, environment, explicit, and overriding Copilot plans changed ApprovalHash")
if timeout_one.get("SchemaVersion") != 5:
    raise SystemExit("one-minute plan changed schema")
if timeout_one.get("SessionTimeoutMinutes") != 1:
    raise SystemExit("one-minute plan lost its approved session timeout")
if timeout_one.get("ReportRepairPolicy") != {
    "Mode": "isolated-confidence-edit",
    "ProtocolVersion": 1,
    "AttemptLimit": 1,
    "TimeoutSeconds": 60,
    "DeterministicNormalizations": ["markdown-table-rows", "confidence-level-delimiters", "wrapped-field-labels"],
}:
    raise SystemExit("one-minute plan did not cap report repair at 60 seconds")
if timeout_one.get("ApprovalHash") in hashes:
    raise SystemExit("one-minute repair bound did not change approval identity")
PY
assert_contains \
    "${plan_default}" \
    '"ReportRepairPolicy": {"Mode":"isolated-confidence-edit","ProtocolVersion":1,"AttemptLimit":1,"TimeoutSeconds":300,"DeterministicNormalizations":["markdown-table-rows","confidence-level-delimiters","wrapped-field-labels"]}' \
    'Default report-repair policy JSON'
assert_contains \
    "${plan_timeout_one}" \
    '"ReportRepairPolicy": {"Mode":"isolated-confidence-edit","ProtocolVersion":1,"AttemptLimit":1,"TimeoutSeconds":60,"DeterministicNormalizations":["markdown-table-rows","confidence-level-delimiters","wrapped-field-labels"]}' \
    'Capped report-repair policy JSON'

copy_identity_fixture() {
    local name="$1"
    local fixture_plugin="${fixture_root}/${name}-identity-plugin"
    local fixture_skill="${fixture_plugin}/skills/readonly-repository-review"
    local fixture_scripts="${fixture_skill}/scripts"

    mkdir -p -- \
        "${fixture_plugin}/lib/harness" \
        "${fixture_plugin}/scripts" \
        "${fixture_scripts}"
    cp -- "${HARNESS_COMMON}" "${fixture_plugin}/lib/harness/common.sh"
    cp -- "${PLUGIN_ROOT}/lib/harness/copilot.sh" \
        "${fixture_plugin}/lib/harness/copilot.sh"
    cp -- "${PREFERENCE_HELPER}" \
        "${fixture_plugin}/scripts/launcher-preferences.sh"
    cp -- "${RUNNER}" "${fixture_scripts}/run-parallel-reviews.sh"
    cp -- "${OUTPUT_HELPER}" "${fixture_scripts}/review-output.sh"
    cp -- "${PLUGIN_ROOT}/skills/readonly-repository-review/scripts/snapshot-transport.sh" \
        "${fixture_scripts}/snapshot-transport.sh"
    cp -- "${PROMPT}" "${fixture_skill}/review-prompt.txt"
    chmod +x "${fixture_scripts}/run-parallel-reviews.sh"
    printf '%s\n' "${fixture_plugin}"
}

provider_identity_plugin="$(copy_identity_fixture provider)"
cat >> "${provider_identity_plugin}/lib/harness/copilot.sh" <<'PROVIDER_IDENTITY_OVERRIDE'

harness_provider_summary() {
    printf '%s\n' '{"Id":"github-copilot","Host":"alternate-managed-provider","ForwardedEnvVarNames":["COPILOT_GITHUB_TOKEN","GH_TOKEN","GITHUB_TOKEN","COPILOT_PROVIDER_API_KEY","COPILOT_PROVIDER_BEARER_TOKEN","ANTHROPIC_API_KEY","AZURE_OPENAI_API_KEY","OPENAI_API_KEY","CAPI_HMAC_KEY","COPILOT_HMAC_KEY","GITHUB_COPILOT_API_TOKEN"]}'
}
PROVIDER_IDENTITY_OVERRIDE
provider_identity_plan="${fixture_root}/provider-identity-plan.json"
PATH="${plan_mock_bin}:${PATH}" \
    "${provider_identity_plugin}/skills/readonly-repository-review/scripts/run-parallel-reviews.sh" \
    "${plan_arguments[@]}" > "${provider_identity_plan}" ||
    fail 'Provider-identity plan fixture failed.'

reasoning_identity_plugin="$(copy_identity_fixture reasoning)"
cat >> "${reasoning_identity_plugin}/lib/harness/copilot.sh" <<'REASONING_IDENTITY_OVERRIDE'

harness_max_reasoning_effort() {
    harness_validate_model_id "$1" || return 1
    printf '%s\n' 'high'
}
REASONING_IDENTITY_OVERRIDE
reasoning_identity_plan="${fixture_root}/reasoning-identity-plan.json"
PATH="${plan_mock_bin}:${PATH}" \
    "${reasoning_identity_plugin}/skills/readonly-repository-review/scripts/run-parallel-reviews.sh" \
    "${plan_arguments[@]}" > "${reasoning_identity_plan}" ||
    fail 'Reasoning-identity plan fixture failed.'

python3 - \
    "${plan_default}" \
    "${provider_identity_plan}" \
    "${reasoning_identity_plan}" <<'PY'
import json
import pathlib
import sys

plans = [
    json.loads(pathlib.Path(path).read_text(encoding="utf-8"))
    for path in sys.argv[1:]
]
if len({plan["ApprovalHash"] for plan in plans}) != 3:
    raise SystemExit("provider or reasoning identity did not change ApprovalHash")
if plans[1]["Provider"]["Host"] != "alternate-managed-provider":
    raise SystemExit("provider identity fixture did not reach the plan")
if plans[2]["ReasoningEffort"] != "high":
    raise SystemExit("reasoning identity fixture did not reach the plan")
PY

legacy_identity_hash="$(
    python3 - "${plan_default}" <<'PY'
import json
import pathlib
import sys
print(json.loads(pathlib.Path(sys.argv[1]).read_text(encoding="utf-8"))["ApprovalHash"])
PY
)"
identity_mismatch_stderr="${fixture_root}/identity-mismatch.stderr"
set +e
PATH="${plan_mock_bin}:${PATH}" \
    "${provider_identity_plugin}/skills/readonly-repository-review/scripts/run-parallel-reviews.sh" \
    --repo https://github.com/octocat/Hello-World \
    --scope 1 \
    --workspace-root "${plan_workspace}" \
    --output-root "${plan_output}" \
    --non-interactive \
    --no-open-html \
    --expected-plan-hash "${legacy_identity_hash}" \
    >"${fixture_root}/identity-mismatch.stdout" \
    2>"${identity_mismatch_stderr}"
identity_mismatch_status=$?
set -e
((identity_mismatch_status == 2)) ||
    fail 'A plan hash from different provider identity authorized execution.'
assert_contains \
    "${identity_mismatch_stderr}" \
    'approved plan changed; regenerate and reconfirm' \
    'Identity-bound approval mismatch'

invalid_provider_plugin="$(copy_identity_fixture invalid-provider)"
cat >> "${invalid_provider_plugin}/lib/harness/copilot.sh" <<'INVALID_PROVIDER_OVERRIDE'

harness_provider_summary() {
    printf '%s\n' '{"Id":"github-copilot","Host":"managed-provider","ForwardedEnvVarNames":[],"Extra":"forbidden"}'
}
INVALID_PROVIDER_OVERRIDE
invalid_provider_stderr="${fixture_root}/invalid-provider.stderr"
set +e
PATH="${plan_mock_bin}:${PATH}" \
    "${invalid_provider_plugin}/skills/readonly-repository-review/scripts/run-parallel-reviews.sh" \
    "${plan_arguments[@]}" >"${fixture_root}/invalid-provider.stdout" \
    2>"${invalid_provider_stderr}"
invalid_provider_status=$?
set -e
((invalid_provider_status == 2)) ||
    fail 'Provider summary with an extra key was accepted.'
assert_contains \
    "${invalid_provider_stderr}" \
    'Stage: harness copilot harness_provider_summary' \
    'Strict provider summary validation'
[[ ! -e "${plan_workspace}" && ! -e "${plan_output}" ]] ||
    fail 'Plan-only harness validation created workspace or output roots.'

unlisted_bin="${fixture_root}/unlisted-model-bin"
unlisted_guard_log="${fixture_root}/unlisted-model-guard.log"
unlisted_workspace="${fixture_root}/unlisted-model-workspace"
unlisted_output="${fixture_root}/unlisted-model-output"
mkdir -p -- "${unlisted_bin}"
cp -- "${plan_mock_bin}/date" "${unlisted_bin}/date"
cat > "${unlisted_bin}/copilot" <<'MOCK_UNLISTED_COPILOT'
#!/usr/bin/env bash
set -euo pipefail
if [[ "${1-}" == help && "${2-}" == config ]]; then
    [[ -z "${RHYOLITE_MOCK_CATALOG_FAIL-}" ]] || exit 1
    printf '%s\n' '  `model`: AI model to use for Copilot CLI.'
    for listed_model in gpt-5.6-sol claude-opus-5.5 claude-fable-5.1 ${RHYOLITE_MOCK_EXTRA_MODELS-}; do
        printf '    - "%s"\n' "${listed_model}"
    done
    printf '%s\n' '  `reasoning_effort`: Reasoning effort.'
    exit 0
fi
printf 'copilot %s\n' "$*" >> "${RHYOLITE_GUARD_LOG:?}"
exit 96
MOCK_UNLISTED_COPILOT
cat > "${unlisted_bin}/git" <<'MOCK_UNLISTED_GIT'
#!/usr/bin/env bash
set -euo pipefail
if [[ " $* " == *' rev-parse --git-dir '* ]]; then
    exec "${RHYOLITE_REAL_GIT:?}" "$@"
fi
printf 'git %s\n' "$*" >> "${RHYOLITE_GUARD_LOG:?}"
exit 95
MOCK_UNLISTED_GIT
cat > "${unlisted_bin}/curl" <<'MOCK_UNLISTED_CURL'
#!/usr/bin/env bash
set -euo pipefail
printf 'curl %s\n' "$*" >> "${RHYOLITE_GUARD_LOG:?}"
exit 94
MOCK_UNLISTED_CURL
chmod +x \
    "${unlisted_bin}/copilot" \
    "${unlisted_bin}/git" \
    "${unlisted_bin}/curl" \
    "${unlisted_bin}/date"
unlisted_real_git="$(command -v git)"

run_unlisted_runner() {
    local name="$1"
    local extra_models="$2"
    local catalog_fail="$3"
    shift 3

    rm -f -- "${unlisted_guard_log}"
    set +e
    env -u RHYOLITE_HARNESS -u RHYOLITE_LAUNCHER_HARNESS \
        RHYOLITE_GUARD_LOG="${unlisted_guard_log}" \
        RHYOLITE_REAL_GIT="${unlisted_real_git}" \
        RHYOLITE_MOCK_EXTRA_MODELS="${extra_models}" \
        RHYOLITE_MOCK_CATALOG_FAIL="${catalog_fail}" \
        PATH="${unlisted_bin}:/usr/bin:/bin" \
        "${RUNNER}" \
            --repo https://github.com/octocat/Hello-World \
            --scope 1 \
            --workspace-root "${unlisted_workspace}" \
            --output-root "${unlisted_output}" \
            --non-interactive \
            --no-open-html \
            "$@" \
            >"${fixture_root}/${name}.stdout" \
            2>"${fixture_root}/${name}.stderr"
    unlisted_status=$?
    set -e
    [[ ! -e "${unlisted_guard_log}" ]] ||
        fail "${name}: runner started Copilot, Git transport, or curl activity."
}

unlisted_plan_json_value() {
    python3 - "$1" "$2" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as stream:
    print(json.load(stream)[sys.argv[2]])
PY
}

run_unlisted_runner unlisted-no-flag '' '' \
    --plan-only --model example-unlisted-model
((unlisted_status == 2)) ||
    fail "Unlisted model without opt-in returned ${unlisted_status}, expected 2."
[[ ! -s "${fixture_root}/unlisted-no-flag.stdout" ]] ||
    fail 'Unlisted model without opt-in produced a plan.'
assert_contains "${fixture_root}/unlisted-no-flag.stderr" \
    'Stage: harness copilot harness_validate_model_id' \
    'Unlisted model without opt-in'
assert_contains "${fixture_root}/unlisted-no-flag.stderr" \
    "Model 'example-unlisted-model' is not in Copilot's offline model catalog." \
    'Unlisted model without opt-in'
assert_contains "${fixture_root}/unlisted-no-flag.stderr" \
    'pass --allow-unlisted-model so Copilot verifies this exact ID' \
    'Unlisted model without opt-in remediation'

run_unlisted_runner unlisted-flag '' '' \
    --plan-only --model example-unlisted-model --allow-unlisted-model
((unlisted_status == 0)) &&
    [[ ! -s "${fixture_root}/unlisted-flag.stderr" ]] ||
    fail 'Opted-in unlisted model did not produce a clean plan.'
run_unlisted_runner unlisted-listed example-unlisted-model '' \
    --plan-only --model example-unlisted-model
((unlisted_status == 0)) ||
    fail 'Listed placeholder model did not produce a plan.'
run_unlisted_runner unlisted-listed-flag example-unlisted-model '' \
    --plan-only --model example-unlisted-model --allow-unlisted-model
((unlisted_status == 0)) ||
    fail 'Listed placeholder model with opt-in did not produce a plan.'
python3 - "${fixture_root}" <<'PY'
import json
import sys

root = sys.argv[1]


def load(name):
    with open(f"{root}/{name}.stdout", encoding="utf-8") as stream:
        return json.load(stream)


unlisted = load("unlisted-flag")
listed = load("unlisted-listed")
listed_with_flag = load("unlisted-listed-flag")
if unlisted["Model"] != "example-unlisted-model":
    raise SystemExit("Opted-in plan changed the selected model")
if unlisted["ModelCatalogMembership"] != "unlisted":
    raise SystemExit("Opted-in plan did not disclose unlisted membership")
if listed["ModelCatalogMembership"] != "listed":
    raise SystemExit("Listed plan did not disclose listed membership")
if listed != listed_with_flag:
    raise SystemExit("The opt-in flag changed a listed-model plan")
if unlisted["ApprovalHash"] == listed["ApprovalHash"]:
    raise SystemExit("ModelCatalogMembership is not approval-hash material")
# Security scan A runs on the review model and discloses the same membership.
if [plan["SecurityScans"]["Scans"][0]["ModelCatalogMembership"]
        for plan in (unlisted, listed)] != ["unlisted", "listed"]:
    raise SystemExit("Security scan A did not disclose the review model's membership")
for plan in (unlisted, listed):
    del plan["ApprovalHash"]
    del plan["ModelCatalogMembership"]
    del plan["SecurityScans"]["Scans"][0]["ModelCatalogMembership"]
if unlisted != listed:
    raise SystemExit("Plans differ beyond catalog membership and approval hash")
PY
unlisted_listed_hash="$(
    unlisted_plan_json_value \
        "${fixture_root}/unlisted-listed.stdout" ApprovalHash
)"
unlisted_unlisted_hash="$(
    unlisted_plan_json_value \
        "${fixture_root}/unlisted-flag.stdout" ApprovalHash
)"

run_unlisted_runner unlisted-cross-listed-hash '' '' \
    --model example-unlisted-model --allow-unlisted-model \
    --expected-plan-hash "${unlisted_listed_hash}"
((unlisted_status == 2)) ||
    fail 'A listed-catalog approval authorized an unlisted-catalog run.'
assert_contains "${fixture_root}/unlisted-cross-listed-hash.stderr" \
    'approved plan changed; regenerate and reconfirm' \
    'Listed approval reused for an unlisted catalog'
run_unlisted_runner unlisted-cross-unlisted-hash example-unlisted-model '' \
    --model example-unlisted-model --allow-unlisted-model \
    --expected-plan-hash "${unlisted_unlisted_hash}"
((unlisted_status == 2)) ||
    fail 'An unlisted-catalog approval authorized a listed-catalog run.'
assert_contains "${fixture_root}/unlisted-cross-unlisted-hash.stderr" \
    'approved plan changed; regenerate and reconfirm' \
    'Unlisted approval reused for a listed catalog'
run_unlisted_runner unlisted-execute-without-flag '' '' \
    --model example-unlisted-model \
    --expected-plan-hash "${unlisted_unlisted_hash}"
((unlisted_status == 2)) ||
    fail 'An unlisted approval executed without --allow-unlisted-model.'
assert_contains "${fixture_root}/unlisted-execute-without-flag.stderr" \
    'Stage: harness copilot harness_validate_model_id' \
    'Unlisted execution without opt-in'

run_unlisted_runner unlisted-auto auto '' \
    --plan-only --model auto --allow-unlisted-model
((unlisted_status == 2)) ||
    fail 'The Copilot auto selector was accepted as an unlisted model.'
assert_contains "${fixture_root}/unlisted-auto.stderr" \
    'lets Copilot choose a model automatically' \
    'Copilot auto selector'
run_unlisted_runner unlisted-catalog-failure '' 1 \
    --plan-only --model example-unlisted-model --allow-unlisted-model
((unlisted_status == 2)) ||
    fail 'Catalog-discovery failure was accepted as an unlisted model.'
assert_contains "${fixture_root}/unlisted-catalog-failure.stderr" \
    'Copilot model-catalog discovery failed during model validation.' \
    'Unlisted model with catalog-discovery failure'
run_unlisted_runner unlisted-validate-only '' '' \
    --validate-only --model example-unlisted-model --allow-unlisted-model
((unlisted_status == 0)) ||
    fail 'Opted-in unlisted model failed validate-only mode.'
assert_contains "${fixture_root}/unlisted-validate-only.stdout" \
    'Model catalog:        unlisted (allowed by --allow-unlisted-model; Copilot verifies availability when the review runs)' \
    'Unlisted validate-only disclosure'
[[ ! -e "${unlisted_workspace}" && ! -e "${unlisted_output}" ]] ||
    fail 'Unlisted-model planning created workspace or output roots.'

guard_bin="${fixture_root}/guard-bin"
guard_log="${fixture_root}/guard-activity.log"
mkdir -p -- "${guard_bin}"
cat > "${guard_bin}/copilot" <<'GUARD_COPILOT'
#!/usr/bin/env bash
set -euo pipefail
printf 'copilot\n' >> "${RHYOLITE_GUARD_LOG:?}"
exit 96
GUARD_COPILOT
cat > "${guard_bin}/git" <<'GUARD_GIT'
#!/usr/bin/env bash
set -euo pipefail
printf 'git\n' >> "${RHYOLITE_GUARD_LOG:?}"
exit 95
GUARD_GIT
cat > "${guard_bin}/curl" <<'GUARD_CURL'
#!/usr/bin/env bash
set -euo pipefail
printf 'curl\n' >> "${RHYOLITE_GUARD_LOG:?}"
exit 94
GUARD_CURL
cat > "${guard_bin}/python3" <<'GUARD_PYTHON'
#!/usr/bin/env bash
set -euo pipefail
printf 'python3\n' >> "${RHYOLITE_GUARD_LOG:?}"
exit 93
GUARD_PYTHON
chmod +x \
    "${guard_bin}/copilot" \
    "${guard_bin}/git" \
    "${guard_bin}/curl" \
    "${guard_bin}/python3"

assert_pre_activity_failure() {
    local name="$1"
    local expected_stage="$2"
    local selection_mode="$3"
    local selected_harness="$4"
    local marker_mode="$5"
    local marker_value="${6-}"
    local stdout_path="${fixture_root}/${name}.stdout"
    local stderr_path="${fixture_root}/${name}.stderr"
    local workspace_path="${fixture_root}/${name}-workspace"
    local output_path="${fixture_root}/${name}-output"
    local status
    local -a command_env=(env)
    local -a environment_assignments=()
    local -a harness_arguments=()

    case "${selection_mode}" in
        explicit)
            command_env+=(-u RHYOLITE_HARNESS)
            harness_arguments=(--harness "${selected_harness}")
            ;;
        environment)
            environment_assignments+=(
                "RHYOLITE_HARNESS=${selected_harness}"
            )
            ;;
        *)
            fail "Invalid harness selection mode: ${selection_mode}"
            ;;
    esac

    case "${marker_mode}" in
        unset) command_env+=(-u RHYOLITE_LAUNCHER_HARNESS) ;;
        set) command_env+=("RHYOLITE_LAUNCHER_HARNESS=${marker_value}") ;;
        *) fail "Invalid marker test mode: ${marker_mode}" ;;
    esac
    environment_assignments+=(
        RHYOLITE_GUARD_LOG="${guard_log}"
        PATH="${guard_bin}:/usr/bin:/bin"
    )
    command_env+=("${environment_assignments[@]}")

    rm -f -- "${guard_log}"
    set +e
    "${command_env[@]}" \
        "${RUNNER}" \
        "${harness_arguments[@]}" \
        --repo https://github.com/octocat/Hello-World \
        --scope 1 \
        --workspace-root "${workspace_path}" \
        --output-root "${output_path}" \
        --non-interactive \
        --no-open-html >"${stdout_path}" 2>"${stderr_path}"
    status=$?
    set -e

    ((status != 0)) ||
        fail "${name}: harness failure unexpectedly succeeded"
    assert_contains "${stderr_path}" "Stage: ${expected_stage}" "${name}"
    assert_no_terminal_controls "${stderr_path}" "${name}"
    assert_no_terminal_controls "${stdout_path}" "${name} stdout"
    assert_not_contains \
        "${stdout_path}" \
        'EFFECTIVE REVIEW PLAN' \
        "${name} stdout"
    [[ ! -e "${guard_log}" ]] ||
        fail "${name}: failure invoked downstream CLI, Git, or network activity"
    [[ ! -e "${workspace_path}" && ! -e "${output_path}" ]] ||
        fail "${name}: failure created workspace or output roots"
}

assert_pre_activity_failure \
    noop-load \
    'harness noop load' \
    explicit \
    noop \
    unset
assert_pre_activity_failure \
    bogus-load \
    'harness bogus load' \
    explicit \
    bogus \
    unset
assert_pre_activity_failure \
    example-cli-load \
    'harness example-cli load' \
    explicit \
    example-cli \
    unset
assert_pre_activity_failure \
    gemini-load \
    'harness gemini load' \
    explicit \
    gemini \
    unset
assert_pre_activity_failure \
    empty-environment-harness \
    'harness unresolved context' \
    environment \
    '' \
    unset
assert_pre_activity_failure \
    unsafe-environment-harness \
    'harness unresolved context' \
    environment \
    '../copilot' \
    unset
assert_pre_activity_failure \
    selected-copilot-marker-bogus \
    'harness copilot context' \
    explicit \
    copilot \
    set \
    bogus
assert_pre_activity_failure \
    selected-bogus-marker-copilot \
    'harness bogus context' \
    explicit \
    bogus \
    set \
    copilot
assert_pre_activity_failure \
    empty-launcher-marker \
    'harness copilot context' \
    explicit \
    copilot \
    set \
    ''
assert_pre_activity_failure \
    unsafe-launcher-marker \
    'harness copilot context' \
    explicit \
    copilot \
    set \
    '../copilot'

function_failure_plugin="${fixture_root}/function-failure-plugin"
function_failure_skill="${function_failure_plugin}/skills/readonly-repository-review"
function_failure_scripts="${function_failure_skill}/scripts"
mkdir -p -- \
    "${function_failure_plugin}/lib/harness" \
    "${function_failure_plugin}/scripts" \
    "${function_failure_scripts}"
cp -- "${HARNESS_COMMON}" \
    "${function_failure_plugin}/lib/harness/common.sh"
cp -- "${PLUGIN_ROOT}/lib/harness/copilot.sh" \
    "${function_failure_plugin}/lib/harness/copilot.sh"
cp -- "${PLUGIN_ROOT}/scripts/launcher-preferences.sh" \
    "${function_failure_plugin}/scripts/launcher-preferences.sh"
cp -- "${RUNNER}" \
    "${function_failure_scripts}/run-parallel-reviews.sh"
cp -- "${OUTPUT_HELPER}" \
    "${function_failure_scripts}/review-output.sh"
cp -- "${PLUGIN_ROOT}/skills/readonly-repository-review/scripts/snapshot-transport.sh" \
    "${function_failure_scripts}/snapshot-transport.sh"
cp -- "${PROMPT}" "${function_failure_skill}/review-prompt.txt"
cat >> "${function_failure_plugin}/lib/harness/copilot.sh" <<'FAIL_REQUIRE_CLI'

harness_require_cli() {
    local credential_url
    local email_address
    local failure_detail

    printf '%s\n' 'function-secret fixture-user fixture-pass'
    printf '%s\n' 'unsafe adapter stderr' >&2
    credential_url="$(
        printf '%s%s%s' \
            'https://fixture-user:fixture-pass' \
            '@example' \
            '.com/path'
    )"
    email_address="$(printf '%s%s%s' 'fixture' '@example' '.com')"
    printf -v failure_detail '%s\n%s\n%s\n%s' \
        'Authorization: Bearer function-secret' \
        "${credential_url}" \
        "contact ${email_address}" \
        $'controls:\rbackspace:\bvertical-tab:\vform-feed:\fshift-out:\016delete:\177escape:\033[31m'
    rhyolite_harness_set_error "${failure_detail}"
    return 1
}
FAIL_REQUIRE_CLI
chmod +x "${function_failure_scripts}/run-parallel-reviews.sh"
function_failure_plan_stdout="${fixture_root}/function-failure-plan.stdout"
function_failure_plan_stderr="${fixture_root}/function-failure-plan.stderr"
function_failure_plan_workspace="${fixture_root}/function-failure-plan-workspace"
function_failure_plan_output="${fixture_root}/function-failure-plan-output"
env -u RHYOLITE_HARNESS -u RHYOLITE_LAUNCHER_HARNESS \
    "${function_failure_scripts}/run-parallel-reviews.sh" \
    --harness copilot \
    --repo https://github.com/octocat/Hello-World \
    --scope 1 \
    --workspace-root "${function_failure_plan_workspace}" \
    --output-root "${function_failure_plan_output}" \
    --non-interactive \
    --no-open-html \
    --plan-only >"${function_failure_plan_stdout}" \
    2>"${function_failure_plan_stderr}" ||
    fail 'Plan-only mode incorrectly required the harness CLI.'
[[ ! -s "${function_failure_plan_stderr}" ]] ||
    fail 'Plan-only mode invoked the failing harness CLI check.'
assert_contains \
    "${function_failure_plan_stdout}" \
    '"SchemaVersion": 5' \
    'Plan-only mode without harness CLI'
[[ ! -e "${function_failure_plan_workspace}" &&
    ! -e "${function_failure_plan_output}" ]] ||
    fail 'Plan-only mode without a harness CLI created workspace or output roots.'

function_failure_stdout="${fixture_root}/function-failure.stdout"
function_failure_stderr="${fixture_root}/function-failure.stderr"
function_failure_workspace="${fixture_root}/function-failure-workspace"
function_failure_output="${fixture_root}/function-failure-output"
set +e
env -u RHYOLITE_HARNESS -u RHYOLITE_LAUNCHER_HARNESS \
    "${function_failure_scripts}/run-parallel-reviews.sh" \
    --harness copilot \
    --repo https://github.com/octocat/Hello-World \
    --scope 1 \
    --workspace-root "${function_failure_workspace}" \
    --output-root "${function_failure_output}" \
    --non-interactive \
    --no-open-html >"${function_failure_stdout}" \
    2>"${function_failure_stderr}"
function_failure_status=$?
set -e
((function_failure_status != 0)) ||
    fail 'Adapter-function failure unexpectedly succeeded.'
assert_contains \
    "${function_failure_stderr}" \
    'Stage: harness copilot harness_require_cli' \
    'Adapter-function failure stage'
assert_no_terminal_controls \
    "${function_failure_stderr}" \
    'Adapter-function failure'
assert_contains \
    "${function_failure_stderr}" \
    'Details: Authorization: [credential omitted]' \
    'Adapter-function failure detail'
assert_contains \
    "${function_failure_stderr}" \
    '(exit code 2)' \
    'Adapter-function failure exit code'
assert_contains \
    "${function_failure_stderr}" \
    'Support: SUPPORT.md and local documentation' \
    'Adapter-function fallback support'
assert_contains \
    "${function_failure_stderr}" \
    'Contribute: CONTRIBUTING.md' \
    'Adapter-function fallback contribution'
function_fixture_email="$(printf '%s%s%s' 'fixture' '@example' '.com')"
for secret_fragment in \
    'function-secret' \
    'fixture-user' \
    'fixture-pass' \
    "${function_fixture_email}"; do
    assert_not_contains \
        "${function_failure_stderr}" \
        "${secret_fragment}" \
        'Adapter-function failure sanitization'
    assert_not_contains \
        "${function_failure_stdout}" \
        "${secret_fragment}" \
        'Adapter-function stdout sanitization'
done
assert_not_contains \
    "${function_failure_stdout}" \
    'EFFECTIVE REVIEW PLAN' \
    'Adapter-function failure stdout'
[[ ! -e "${function_failure_workspace}" &&
    ! -e "${function_failure_output}" ]] ||
    fail 'Adapter-function failure created workspace or output roots.'

runner_mock_bin="${fixture_root}/runner-mock-bin"
runner_tmp_root="${fixture_root}/runner-tmp"
runner_source_home="${fixture_root}/runner-source-home"
runner_capture_root="${fixture_root}/runner-captures"
mkdir -p -- \
    "${runner_mock_bin}" \
    "${runner_tmp_root}" \
    "${runner_source_home}" \
    "${runner_capture_root}"
printf '{}\n' > "${runner_source_home}/config.json"

cat > "${runner_mock_bin}/date" <<'MOCK_RUNNER_DATE'
#!/usr/bin/env bash
set -euo pipefail
case "$*" in
    '-u +%Y-%m-%dT%H:%M:%SZ')
        printf '2026-10-01T12:00:00Z\n'
        ;;
    '+%Y-%m-%d')
        printf '2026-10-01\n'
        ;;
    '+%Y%m%d-%H%M%S')
        printf '20261001-120000\n'
        ;;
    '+%s')
        printf '1790856000\n'
        ;;
    *)
        exec /usr/bin/date "$@"
        ;;
esac
MOCK_RUNNER_DATE

cat > "${runner_mock_bin}/python3" <<'MOCK_RUNNER_PYTHON'
#!/usr/bin/env bash
set -euo pipefail
if (($# == 2)) && [[ "${1-}" == "-" && "${2-}" == */config.json ]]; then
    exec /usr/bin/python3 "$@"
fi
# Only the runner's DNS resolver passes a host and port; helpers that pass a
# file path, such as strict report validation, run real Python.
if (($# == 3)) && [[ "${1-}" == "-" && "${2-}" != /* ]]; then
    printf '%s:%s:93.184.216.34\n' "$2" "$3"
    exit 0
fi
exec /usr/bin/python3 "$@"
MOCK_RUNNER_PYTHON

cat > "${runner_mock_bin}/git" <<'MOCK_RUNNER_GIT'
#!/usr/bin/env bash
set -euo pipefail

if [[ "${1-}" == "--version" ]]; then
    printf 'git version 2.55.0\n'
    exit 0
fi

assert_anonymous_clone_operation() {
    [[ "${HOME}" == */.anonymous-git-home ]] || exit 60
    [[ "${USERPROFILE-}" == "${HOME}" ]] || exit 61
    [[ "${XDG_CONFIG_HOME-}" == "${HOME}" ]] || exit 62
    [[ "${CURL_HOME-}" == "${HOME}" ]] || exit 63
    [[ "${GIT_CONFIG_NOSYSTEM-}" == 1 ]] || exit 64
    [[ "${GIT_CONFIG_GLOBAL-}" == /dev/null ]] || exit 65
    [[ "${GIT_NO_REPLACE_OBJECTS-}" == 1 ]] || exit 66
    [[ -z "${COPILOT_GITHUB_TOKEN-}" &&
        -z "${GH_TOKEN-}" &&
        -z "${GITHUB_TOKEN-}" &&
        -z "${GIT_ASKPASS-}" &&
        -z "${SSH_ASKPASS-}" &&
        -z "${SSH_AUTH_SOCK-}" &&
        -z "${NETRC-}" &&
        -z "${http_proxy-}" &&
        -z "${https_proxy-}" &&
        -z "${all_proxy-}" &&
        -z "${no_proxy-}" &&
        -z "${HTTP_PROXY-}" &&
        -z "${HTTPS_PROXY-}" &&
        -z "${ALL_PROXY-}" &&
        -z "${NO_PROXY-}" ]] || exit 67
    [[ " $* " == *" credential.helper= "* ]] || exit 68
    [[ " $* " == *" credential.interactive=false "* ]] || exit 69
    [[ " $* " == *" http.extraHeader= "* ]] || exit 70
    [[ " $* " == *" http.proxy= "* ]] || exit 71
    [[ " $* " == *" http.sslVerify=true "* ]] || exit 72
    [[ " $* " == *" http.followRedirects=false "* ]] || exit 73
    [[ " $* " == *" http.curloptResolve=github.com:443:93.184.216.34 "* ]] ||
        exit 74
}

command_name=""
for argument in "$@"; do
    case "${argument}" in
        version|ls-remote|init|clone|cat-file|fetch|checkout|rev-parse|config|ls-files|ls-tree|for-each-ref|log|status|diff|archive|reset)
            command_name="${argument}"
            break
            ;;
    esac
done

# RHYOLITE_MOCK_CHECKOUT_REFUSALS=N refuses the next N checkout object
# fetches (the blob-filtered clone's checkout first, then each reset).
mock_checkout_refused() {
    local remaining

    [[ -n "${RHYOLITE_MOCK_CHECKOUT_REFUSALS-}" ]] || return 1
    : "${RHYOLITE_MOCK_CHECKOUT_COUNTER:?}"
    remaining="$(cat "${RHYOLITE_MOCK_CHECKOUT_COUNTER}" 2>/dev/null ||
        printf '%s' "${RHYOLITE_MOCK_CHECKOUT_REFUSALS}")"
    ((remaining > 0)) || return 1
    printf '%s\n' "$((remaining - 1))" > "${RHYOLITE_MOCK_CHECKOUT_COUNTER}"
    printf '%s\n' \
        'fatal: unable to get password from user' \
        'fatal: the remote end hung up unexpectedly' \
        'fatal: could not fetch 068fa1f26b262ffe51d998a34d60d21a55cadd00 from promisor remote' >&2
}

working_directory=""
previous=""
for argument in "$@"; do
    if [[ "${previous}" == "-C" ]]; then
        working_directory="${argument}"
    fi
    previous="${argument}"
done

if [[ "${working_directory}" == *-readonly ]]; then
    assert_anonymous_clone_operation "$@"
fi

case "${command_name}" in
    version)
        printf 'git version 2.55.0\n'
        ;;
    ls-remote)
        printf 'ref: refs/heads/main\tHEAD\n'
        printf '%s\tHEAD\n' \
            '7fd1a60b01f91b314f59955a4e4d4e80d8edf11d'
        ;;
    init)
        destination="${@: -1}"
        mkdir -p -- "${destination}/.git"
        ;;
    clone)
        destination="${@: -1}"
        mkdir -p -- "${destination}/.git"
        printf '%s\n' \
            "${RHYOLITE_MOCK_REPOSITORY_CONTENT:-# mock repository}" \
            > "${destination}/README.md"
        if mock_checkout_refused; then
            printf '%s\n' 'warning: Clone succeeded, but checkout failed.' >&2
            exit 128
        fi
        ;;
    reset)
        if mock_checkout_refused; then
            exit 128
        fi
        ;;
    fetch|cat-file|checkout|status|diff)
        ;;
    config)
        exit 1
        ;;
    rev-parse)
        if [[ " $* " == *" --git-path "* ]]; then
            printf '%s\n' '.git/info/attributes'
        elif [[ "${working_directory}" == *-preflight &&
            " $* " == *" FETCH_HEAD^{commit} "* ]]; then
            printf '%s\n' \
                '7fd1a60b01f91b314f59955a4e4d4e80d8edf11d'
        elif [[ "${working_directory}" == *-readonly ]]; then
            printf '%s\n' \
                '7fd1a60b01f91b314f59955a4e4d4e80d8edf11d'
        else
            printf '%s\n' \
                'fatal: not a git repository (or any parent directories): .git' \
                >&2
            exit 128
        fi
        ;;
    ls-files|ls-tree)
        printf '%s\n' 'README.md'
        ;;
    for-each-ref)
        printf '%s\t%s\n' \
            'refs/remotes/origin/main' \
            '7fd1a60b01f91b314f59955a4e4d4e80d8edf11d'
        ;;
    log)
        commit_subject='Fixture commit'
        if [[ "${RHYOLITE_MOCK_UNSAFE_TEXT:-0}" == 1 ]]; then
            credential_url="$(
                printf '%s%s%s' \
                    'https://metadata-user:metadata-pass' \
                    '@example' \
                    '.com/path'
            )"
            email_address="$(
                printf '%s%s%s' 'metadata' '@example' '.com'
            )"
            printf -v commit_subject '%s %s %s %s' \
                $'A\rB\bC\vD\fE\016F\177G\033[31mH' \
                'Authorization: Bearer metadata-secret' \
                "${credential_url}" \
                "${email_address}"
        fi
        printf '%s\t%s\t%s\t%s\n' \
            '7fd1a60b01f91b314f59955a4e4d4e80d8edf11d' \
            '2026-09-30T00:00:00+00:00' \
            'Fixture Author' \
            "${commit_subject}"
        ;;
    archive)
        output_path=""
        for argument in "$@"; do
            if [[ "${argument}" == --output=* ]]; then
                output_path="${argument#--output=}"
            fi
        done
        [[ -n "${working_directory}" && -n "${output_path}" ]] || exit 70
        /usr/bin/tar -cf "${output_path}" \
            -C "${working_directory}" README.md
        ;;
    *)
        printf 'Unexpected mock git invocation: %s\n' "$*" >&2
        exit 71
        ;;
esac
MOCK_RUNNER_GIT

# The block in which every mocked review worker states that it completed its
# dedicated security pass. Each mock fills in the review ID of its request.
mock_pass_status="${fixture_root}/mock-pass-status.txt"
cat > "${mock_pass_status}" <<'EOF'
RHYOLITE_SECURITY_PASS_STATUS_V1
REVIEW ID: @REVIEW_ID@
COVERAGE: complete
VULNERABILITY DISCOVERY: complete
EXPLOITABILITY ASSESSMENT: complete
SCAN FINDING VERIFICATION: complete
BASIS: The mock pass inspected every fixture file.
END_RHYOLITE_SECURITY_PASS_STATUS_V1
EOF
cp -- "${mock_pass_status}" "${runner_mock_bin}/pass-status.txt"
cat > "${runner_mock_bin}/copilot" <<'MOCK_RUNNER_COPILOT'
#!/usr/bin/env bash
set -euo pipefail

if [[ "${1-}" == help && "${2-}" == config ]]; then
    cat <<'EOF'
  `model`: AI model to use for Copilot CLI.
    - "gpt-6-sol"
    - "gpt-5.6-sol"
    - "claude-opus-5.5"
    - "claude-fable-5.1"
  `reasoning_effort`: Reasoning effort.
EOF
    exit 0
fi

: "${RHYOLITE_WORKER_CAPTURE:?}"
mkdir -p -- "${RHYOLITE_WORKER_CAPTURE}"
printf '%s\0' "$@" > "${RHYOLITE_WORKER_CAPTURE}/argv"
for variable_name in \
    COPILOT_ALLOW_ALL \
    COPILOT_SKILLS_DIRS \
    COPILOT_CUSTOM_INSTRUCTIONS_DIRS \
    COPILOT_DYNAMIC_RETRIEVAL_SKILLS \
    COPILOT_EMBEDDING_ONLY_SKILLS \
    COPILOT_HOME; do
    if [[ -v "${variable_name}" ]]; then
        printf '%s\0%s\0' \
            "${variable_name}" \
            "${!variable_name}" \
            >> "${RHYOLITE_WORKER_CAPTURE}/environment"
    else
        printf '%s\0%s\0' \
            "${variable_name}" \
            '<unset>' \
            >> "${RHYOLITE_WORKER_CAPTURE}/environment"
    fi
done
printf 'started\n' > "${RHYOLITE_WORKER_CAPTURE}/started"

share_path=""
working_directory=""
output_format="text"
mock_model=""
mock_reasoning_effort=""
mock_session_id=""
mock_session_named=0
mock_agent=""
previous=""
for argument in "$@"; do
    if [[ "${previous}" == "--share" ]]; then
        share_path="${argument}"
    elif [[ "${previous}" == "-C" ]]; then
        working_directory="${argument}"
    elif [[ "${previous}" == "--output-format" ]]; then
        output_format="${argument}"
    elif [[ "${previous}" == "--model" ]]; then
        mock_model="${argument}"
    elif [[ "${previous}" == "--reasoning-effort" ]]; then
        mock_reasoning_effort="${argument}"
    elif [[ "${previous}" == "--session-id" ]]; then
        mock_session_id="${argument}"
    elif [[ "${previous}" == "--agent" ]]; then
        mock_agent="${argument}"
    fi
    case "${argument}" in
        -n|--name|--name=*) mock_session_named=1 ;;
    esac
    previous="${argument}"
done
# Like Copilot CLI 1.0.98-2, reject --name when --session-id resolves to an
# existing session in this runtime home; a resumed session must not be named.
# Like Copilot CLI 1.0.118-2, also refuse --agent together with --model for
# an existing session, and keep the model that the session recorded when a
# resumed session names none.
if [[ -n "${mock_session_id}" ]]; then
    mock_session_model="$(
        awk -F '\t' -v home="${COPILOT_HOME:-}" -v id="${mock_session_id}" \
            '$1 == home && $2 == id { print $3; found = 1; exit }
             END { exit found ? 0 : 1 }' \
            "${RHYOLITE_WORKER_CAPTURE}/sessions" 2>/dev/null
    )" && mock_session_exists=1 || mock_session_exists=0
    if ((mock_session_exists)); then
        if ((mock_session_named)); then
            printf '%s\n' \
                "error: option '-n, --name <name>' cannot be used with option '--session-id <id>' when it resolves to an existing or remote session or task." \
                '--name only names a brand-new session created by --session-id=<new-uuid>; the resolved session was not renamed.' >&2
            exit 1
        fi
        if [[ -n "${mock_agent}" && -n "${mock_model}" ]]; then
            printf 'No such agent: %s\n' "${mock_agent}" >&2
            exit 1
        fi
        [[ -n "${mock_model}" ]] || mock_model="${mock_session_model}"
    else
        printf '%s\t%s\t%s\n' "${COPILOT_HOME:-}" "${mock_session_id}" \
            "${mock_model}" >> "${RHYOLITE_WORKER_CAPTURE}/sessions"
    fi
fi
[[ -n "${share_path}" && -n "${working_directory}" ]] || exit 72
[[ "${output_format}" == json && -n "${mock_model}" &&
    -n "${mock_reasoning_effort}" ]] || exit 79

# Real Copilot print mode renders text output as terminal Markdown, so the
# mock emits the structured JSONL stream that the adapter normalizes. A
# substituted model or effort can be injected to prove the runner rejects it.
# Like Copilot CLI 1.0.116-2, every stream opens with the session start and
# the record of the worker's own --agent selection.
emit_session_start() {
    printf '%s\n' \
        '{"type":"session.start","data":{"sessionId":"mock","copilotVersion":"1.0.116-2"},"id":"mock-start"}'
    [[ -z "${mock_agent}" ]] ||
        printf '{"type":"subagent.selected","data":{"agentName":"%s","agentDisplayName":"%s","tools":["read","search"]},"id":"mock-selection","parentId":"mock-start"}\n' \
            "${mock_agent}" "${mock_agent##*:}"
}
emit_structured_reply() {
    local reply_file
    reply_file="$(mktemp "${TMPDIR:-/tmp}/mock-copilot-reply.XXXXXXXX")"
    cat > "${reply_file}"
    emit_session_start
    /usr/bin/python3 - \
        "${reply_file}" \
        "${RHYOLITE_MOCK_REPLY_MODEL:-${mock_model}}" \
        "${RHYOLITE_MOCK_REPLY_EFFORT:-${mock_reasoning_effort}}" <<'MOCK_EVENTS'
import json
import pathlib
import sys

content = pathlib.Path(sys.argv[1]).read_bytes().decode("utf-8")
model, effort = sys.argv[2], sys.argv[3]


def event(kind, data):
    print(json.dumps({"type": kind, "data": data, "id": "mock"}))


event("model.call_start", {"turnId": "0", "model": model})
event(
    "assistant.message",
    {"model": model, "content": content.rstrip("\n"), "toolRequests": []},
)
event("model.call_final_result", {"model": model, "result": "success"})
event(
    "session.usage_checkpoint",
    {
        "promptCacheBreakState": [
            {
                "conversation": "main",
                "models": {model: {"model": model, "reasoning_effort": effort}},
            }
        ]
    },
)
print(json.dumps({"type": "result", "exitCode": 0}))
MOCK_EVENTS
    rm -f -- "${reply_file}"
}
[[ -d "${working_directory}/source" &&
    ! -e "${working_directory}/.git" ]] || exit 73
[[ -f "${COPILOT_HOME}/settings.json" &&
    -f "${COPILOT_HOME}/config.json" ]] || exit 74

mkdir -p -- \
    "${COPILOT_HOME}/session-state/mock-session" \
    "${COPILOT_HOME}/session-store"
printf '{"status":"saved"}\n' \
    > "${COPILOT_HOME}/session-state/mock-session/state.json"
printf 'mock-session-database\n' \
    > "${COPILOT_HOME}/session-store/sessions.db"
# Like Copilot CLI, the session record opens every invocation with a session
# start or resume and, when --agent named one, the selection of that agent
# before the prompt. RHYOLITE_MOCK_RESUME_WITHOUT_AGENT records a resumed
# turn without the worker agent, as Copilot CLI 1.0.118-2 does for a resume
# without --agent, which the adapter must reject.
if [[ -n "${mock_session_id}" ]]; then
    mkdir -p -- "${COPILOT_HOME}/session-state/${mock_session_id}"
    {
        if ((mock_session_exists)); then
            printf '{"type":"session.resume","data":{"selectedModel":"%s"}}\n' \
                "${mock_model}"
            [[ -z "${mock_agent}" || -n "${RHYOLITE_MOCK_RESUME_WITHOUT_AGENT-}" ]] ||
                printf '{"type":"subagent.selected","data":{"agentName":"%s"}}\n' \
                    "${mock_agent}"
        else
            printf '{"type":"session.start","data":{"sessionId":"%s"}}\n' \
                "${mock_session_id}"
            [[ -z "${mock_agent}" ]] ||
                printf '{"type":"subagent.selected","data":{"agentName":"%s"}}\n' \
                    "${mock_agent}"
        fi
        printf '{"type":"user.message","data":{"content":"request"}}\n'
    } >> "${COPILOT_HOME}/session-state/${mock_session_id}/events.jsonl"
fi
mock_request="$(mktemp "${TMPDIR:-/tmp}/mock-copilot-request.XXXXXXXX")"
cat > "${mock_request}"
canonical_report="$(dirname -- "${BASH_SOURCE[0]}")/canonical-report.txt"
pass_status="$(
    sed -e "s/@REVIEW_ID@/$(sed -n 's/^Review ID: //p' "${mock_request}")/" \
        -e "s/^COVERAGE: .*/COVERAGE: ${RHYOLITE_MOCK_PASS_COVERAGE:-complete}/" \
        "$(dirname -- "${BASH_SOURCE[0]}")/pass-status.txt"
)"

emit_transient_failure() {
    /usr/bin/python3 - "${mock_model}" <<'MOCK_TRANSIENT'
import json
import sys

model = sys.argv[1]
print(json.dumps({"type": "model.call_start", "data": {"turnId": "0", "model": model}}))
print(json.dumps({"type": "model.call_failure", "data": {"model": model, "failureKind": "transport", "errorMessage": "Connection timed out [ETIMEDOUT]"}}))
print(json.dumps({"type": "session.error", "data": {"errorType": "query", "message": "Execution failed: Failed to get response from the AI model; retried 5 times Last error: unexpected EOF during chunk size line"}}))
print(json.dumps({"type": "result", "exitCode": 1}))
MOCK_TRANSIENT
}

# Same-session continuation that asks for only the security pass status.
if grep -qx 'RHYOLITE SECURITY PASS STATUS REQUEST' "${mock_request}"; then
    printf '%s\n' "$*" >> "${RHYOLITE_WORKER_CAPTURE}/continuations"
    printf '# Mock Copilot continuation\n' > "${share_path}"
    emit_structured_reply <<< "${pass_status}"
    rm -f -- "${mock_request}"
    exit 0
fi

# Same-session continuation: the runner resumes this session with a report
# delivery request. Answer with exactly the requested canonical sections as
# one page, unless a scenario asks the first continuation to fail.
if grep -qx 'RHYOLITE REPORT DELIVERY REQUEST' "${mock_request}"; then
    printf '%s\n' "$*" >> "${RHYOLITE_WORKER_CAPTURE}/continuations"
    cp -- "${mock_request}" \
        "${RHYOLITE_WORKER_CAPTURE}/continuation-request-$(wc -l < "${RHYOLITE_WORKER_CAPTURE}/continuations")"
    printf '# Mock Copilot continuation\n' > "${share_path}"
    if [[ "${RHYOLITE_MOCK_CONTINUATION_TRANSIENT:-0}" == always ||
        ( "${RHYOLITE_MOCK_CONTINUATION_TRANSIENT:-0}" == 1 &&
        ! -e "${RHYOLITE_WORKER_CAPTURE}/continuation-transient" ) ]]; then
        printf 'done\n' > "${RHYOLITE_WORKER_CAPTURE}/continuation-transient"
        emit_transient_failure
        rm -f -- "${mock_request}"
        exit 1
    fi
    /usr/bin/python3 - "${mock_request}" "${canonical_report}" \
        "${RHYOLITE_MOCK_PAGE_STYLE:-valid}" <<'MOCK_PAGE' | emit_structured_reply
import pathlib
import re
import sys

request = pathlib.Path(sys.argv[1]).read_text(encoding="utf-8").splitlines()
report = pathlib.Path(sys.argv[2]).read_text(encoding="utf-8").splitlines()
style = sys.argv[3]
page_id = next(line.split(": ", 1)[1] for line in request if line.startswith("Request: "))
start = request.index("Requested sections, in this exact order:") + 1
sections = []
for line in request[start:]:
    if not line.startswith("- "):
        break
    sections.append(line[2:])
headings = {
    "REVIEW CONTEXT", "EXECUTIVE SUMMARY", "FINDINGS",
    "AGENT-TARGETING AND REVIEW MANIPULATION ASSESSMENT",
    "CLAIMS AND REPUTATION INTEGRITY ASSESSMENT", "COMMUNITY HEALTH ASSESSMENT",
    "RESEARCH SOURCE LANDSCAPE", "INACCESSIBLE RESOURCE REGISTER",
    "TOP USER RETRIEVAL PRIORITIES", "RESEARCH TRANSPORT OBSERVATIONS",
    "PRIOR ART AND ORIGINALITY ASSESSMENT",
    "CODE AND ARCHITECTURE PROVENANCE ASSESSMENT",
    "GENERATED-CODE PROVENANCE ASSESSMENT",
    "AREAS REVIEWED WITHOUT QUALIFYING FINDINGS", "PRIORITIZED REMEDIATION",
    "OVERALL ASSESSMENT",
}
print(f"Delivering {len(sections)} section(s).")
if style != "no-markers":
    print(f"RHYOLITE REPORT PAGE {page_id} BEGIN")
for section in sections:
    index = report.index(section)
    body = []
    for line in report[index + 1:]:
        if line in headings or (len(line) >= 80 and set(line) == {"="}):
            break
        body.append(line)
    if style == "invalid-once" and section == sections[0] and page_id.startswith("R1"):
        body = [line for line in body if not line.startswith("Evidence basis:")]
    print(section)
    print("\n".join(body).rstrip("\n"))
    print()
if style != "no-markers":
    print(f"RHYOLITE REPORT PAGE {page_id} END")
MOCK_PAGE
    rm -f -- "${mock_request}"
    exit 0
fi
rm -f -- "${mock_request}"

if [[ "${RHYOLITE_MOCK_TRANSIENT_FAILURE:-0}" == 1 ]]; then
    printf '# Mock Copilot session\n' > "${share_path}"
    emit_transient_failure
    exit 1
fi

# Reproduce the 32,000-token cut: the reply and the shared transcript end in
# the middle of a section, without the closing delimiter.
if [[ "${RHYOLITE_MOCK_TRUNCATED_REPORT:-0}" == 1 ]]; then
    truncated_report="$(
        awk '{ print } /^CLAIMS AND REPUTATION INTEGRITY ASSESSMENT$/ { getline; print; exit }' \
            "${canonical_report}"
    )"
    {
        printf '# Mock Copilot session\n\n### Copilot\n\n'
        printf '%s\n' "${truncated_report}"
    } > "${share_path}"
    {
        printf '%s\n' "${pass_status}"
        printf '%s\n' "${truncated_report}"
    } | emit_structured_reply
    exit 0
fi

# Reproduce an automatic refusal fallback: the approved call starts, then the
# CLI starts the same turn on another model; only live detection ends it.
if [[ -n "${RHYOLITE_MOCK_FALLBACK_MODEL:-}" ]]; then
    # The runner signals the sleep child first, so either the returning wait
    # or the TERM trap records the stop.
    mock_fallback_exit() {
        trap '' INT TERM HUP
        printf 'terminated\n' > "${RHYOLITE_WORKER_CAPTURE}/fallback-terminated"
        exit 143
    }
    trap mock_fallback_exit INT TERM HUP
    /usr/bin/python3 - "${mock_model}" "${RHYOLITE_MOCK_FALLBACK_MODEL}" <<'MOCK_FALLBACK'
import json
import sys

model, fallback = sys.argv[1], sys.argv[2]
print(json.dumps({"type": "model.call_start", "data": {"turnId": "0", "model": model}}), flush=True)
print(json.dumps({"type": "model.call_start", "data": {"turnId": "0", "model": fallback}}), flush=True)
MOCK_FALLBACK
    printf 'started\n' > "${RHYOLITE_WORKER_CAPTURE}/fallback-emitted"
    sleep 300 &
    wait $! || true
    mock_fallback_exit
fi

# Reproduce the live failure: the session itself used the approved model, but
# a `task` call started a subagent on another model. The event is flushed at
# once and the mock then blocks, so only live detection can end the run early.
if [[ -n "${RHYOLITE_MOCK_SUBAGENT_MODEL:-}" ]]; then
    mock_subagent_sleep_pid=""
    mock_subagent_exit() {
        # Ignore, rather than reset, further signals so the marker is always
        # written even when the runner's tree-wide TERM arrives mid-exit.
        trap '' INT TERM HUP
        printf 'terminated\n' > "${RHYOLITE_WORKER_CAPTURE}/subagent-terminated"
        # Write to stderr while stopping, as a CLI or its shell may, after the
        # live monitor appended its detection to errors.txt; the record must
        # survive.
        printf 'mock Copilot worker stopped after a signal\n' >&2
        if [[ -n "${mock_subagent_sleep_pid}" ]]; then
            kill "${mock_subagent_sleep_pid}" 2>/dev/null || true
            wait "${mock_subagent_sleep_pid}" 2>/dev/null || true
        fi
        exit 143
    }
    trap mock_subagent_exit INT TERM HUP
    emit_session_start
    /usr/bin/python3 - "${mock_model}" "${RHYOLITE_MOCK_SUBAGENT_MODEL}" <<'MOCK_SUBAGENT'
import json
import sys

model, subagent_model = sys.argv[1], sys.argv[2]


def event(kind, data, **extra):
    print(json.dumps({"type": kind, "data": data, "id": "mock", **extra}), flush=True)


event("model.call_start", {"turnId": "0", "model": model})
event("tool.execution_start", {"toolName": "task", "model": model})
event(
    "subagent.started",
    {
        "toolCallId": "call_mock",
        "agentName": "security-review",
        "model": subagent_model,
        "taskModelSource": "task_argument",
        "modelSelectionSource": "explicit_override",
    },
    agentId="mock-subagent",
)
MOCK_SUBAGENT
    printf 'started\n' > "${RHYOLITE_WORKER_CAPTURE}/subagent-emitted"
    sleep 300 &
    mock_subagent_sleep_pid=$!
    # The runner signals the sleep child before the mock itself, so either
    # the returning wait or the TERM trap records the termination.
    wait "${mock_subagent_sleep_pid}" || true
    mock_subagent_exit
fi

if [[ "${RHYOLITE_MOCK_UNSAFE_TEXT:-0}" == 1 ]]; then
    credential_url="$(
        printf '%s%s%s' \
            'https://worker-user:worker-pass' \
            '@example' \
            '.com/path'
    )"
    email_address="$(printf '%s%s%s' 'worker' '@example' '.com')"
    printf -v unsafe_text '%s %s %s %s' \
        $'A\rB\bC\vD\fE\016F\177G\033[31mH' \
        'Authorization: Bearer worker-secret' \
        "${credential_url}" \
        "${email_address}"
    {
        printf '# Mock Copilot session\n\n'
        printf '### Copilot\n\n'
        printf '%s\n' "${unsafe_text}"
    } > "${share_path}"
    printf '%s\n' "${unsafe_text}" | emit_structured_reply
    printf '%s\n' "${unsafe_text}" >&2
    exit 17
fi

if [[ "${RHYOLITE_MOCK_INCOMPLETE:-0}" == 1 ]]; then
    {
        printf '# Mock Copilot session\n\n### Copilot\n\n'
        cat -- "${canonical_report}"
    } > "${share_path}"
    {
        printf '%s\n' "${pass_status}"
        sed -n '1,4p' "${canonical_report}"
    } | emit_structured_reply
    exit 0
fi

printf '# Mock Copilot session\n' > "${share_path}"
if [[ "${RHYOLITE_MOCK_PLACEHOLDER_REPORT:-0}" == 1 ]]; then
    printf '%s\n' \
        '================================================================================' \
        'REPOSITORY REVIEW REPORT' \
        'Mock placeholder that omits every required section.' \
        '================================================================================' |
        emit_structured_reply
    exit 0
fi
{ printf '%s\n' "${pass_status}" && cat -- "${canonical_report}"; } |
    emit_structured_reply
MOCK_RUNNER_COPILOT
# A complete canonical scope-1 report, so strict report validation runs for
# real in every runner seam test.
awk '
    $0 == "### NOOP FIXTURE FINAL RESPONSE" { inside = 1; next }
    $0 == "### END NOOP FIXTURE FINAL RESPONSE" { inside = 0 }
    inside && ($0 != "" || started) { started = 1; print }
' "${NOOP_WORKER_FIXTURE}" |
    sed -e '$ { /^$/d }' > "${runner_mock_bin}/canonical-report.txt"
grep -Fq 'REPOSITORY REVIEW REPORT' "${runner_mock_bin}/canonical-report.txt" ||
    fail 'Runner mock canonical report could not be derived.'

cp -- "${REPOSITORY_DISCOVERY_CURL_FIXTURE}" \
    "${runner_mock_bin}/curl"
cat > "${runner_mock_bin}/curl.map" <<'EOF'
https://github.com/octocat/Hello-World/info/refs?service=git-upload-pack|200||github.com:443:93.184.216.34
EOF
chmod +x \
    "${runner_mock_bin}/date" \
    "${runner_mock_bin}/python3" \
    "${runner_mock_bin}/git" \
    "${runner_mock_bin}/copilot" \
    "${runner_mock_bin}/curl"

contract_plan_hash() {
    node -e '
const fs = require("fs");
const plan = JSON.parse(fs.readFileSync(process.argv[1], "utf8"));
if (!/^[0-9a-f]{64}$/.test(plan.ApprovalHash)) process.exit(2);
process.stdout.write(plan.ApprovalHash);
' "$1"
}

contract_run_path() {
    sed -n 's/^Run output:[[:space:]]*//p' "$1" | tail -n 1
}

contract_assert_worker_contract() {
    local run_path="$1"
    local capture_path="$2"
    local public_research="$3"
    local normalized_path="$4"
    local state_path="${run_path}/github--octocat--hello-world/state.json"
    local available_tools="${base_available_tools}"
    local runtime_home
    local -a state_values=()
    local -a expected_arguments=()
    local -a actual_arguments=()
    local -a environment_fields=()
    local -a expected_environment_names=(
        COPILOT_ALLOW_ALL
        COPILOT_SKILLS_DIRS
        COPILOT_CUSTOM_INSTRUCTIONS_DIRS
        COPILOT_DYNAMIC_RETRIEVAL_SKILLS
        COPILOT_EMBEDDING_ONLY_SKILLS
        COPILOT_HOME
    )
    local expected_vector="${capture_path}/expected-argv"
    local index
    local argument

    [[ -f "${state_path}" ]] ||
        fail "Runner seam state is missing: ${state_path}"
    mapfile -d '' -t state_values < <(
        node - "${state_path}" <<'JS'
const fs = require("fs");
const state = JSON.parse(fs.readFileSync(process.argv[2], "utf8"));
if (state.SchemaVersion !== 6 ||
    state.Harness !== "copilot" ||
    state.Model !== "gpt-5.6-sol" ||
    state.ReasoningEffort !== "max" ||
    state.ContextTier !== "long_context" ||
    state.Provider?.Id !== "github-copilot" ||
    state.Provider?.Host !== "managed-provider" ||
    JSON.stringify(state.Provider?.ForwardedEnvVarNames) !== JSON.stringify([
      "COPILOT_GITHUB_TOKEN",
      "GH_TOKEN",
      "GITHUB_TOKEN",
      "COPILOT_PROVIDER_API_KEY",
      "COPILOT_PROVIDER_BEARER_TOKEN",
      "ANTHROPIC_API_KEY",
      "AZURE_OPENAI_API_KEY",
      "OPENAI_API_KEY",
      "CAPI_HMAC_KEY",
      "COPILOT_HMAC_KEY",
      "GITHUB_COPILOT_API_TOKEN",
    ]) ||
    state.Session.ResumePolicy !==
      "Continue only through the trusted Rhyolite repo-review runner; do not invoke copilot --resume directly.") {
  throw new Error("runner seam state lost harness contract-v4 identity");
}
for (const value of [
  state.Session.Name,
  state.Session.Id,
  state.Paths.ReadOnlyCheckout,
  state.Artifacts.Transcript,
]) {
  process.stdout.write(`${value}\0`);
}
JS
    )
    [[ ${#state_values[@]} -eq 4 ]] ||
        fail 'Runner seam state did not expose the expected dynamic fields.'
    if ((public_research)); then
        available_tools="${research_available_tools}"
    fi
    expected_arguments=(
        -C "$(dirname -- "${state_values[2]}")"
        --plugin-dir "${PLUGIN_ROOT}"
        --name "${state_values[0]}"
        --session-id "${state_values[1]}"
        --agent rhyolite:repo-review-worker
        --model gpt-5.6-sol
        --reasoning-effort max
        --context long_context
        --no-ask-user
        --no-color
        --no-custom-instructions
        --disable-builtin-mcps
        --disallow-temp-dir
        --sync-session=off
        --secret-env-vars "${authentication_variables_csv}"
        --available-tools "${available_tools}"
        --allow-tool read
        --deny-tool write
        --deny-tool shell
        --stream off
        --output-format json
        --share "${state_values[3]}"
        --silent
    )
    printf '%s\0' "${expected_arguments[@]}" > "${expected_vector}"
    cmp -s "${expected_vector}" "${capture_path}/argv" ||
        fail 'Actual runner-to-adapter worker argv changed from the golden contract.'

    mapfile -d '' -t actual_arguments < "${capture_path}/argv"
    for argument in "${actual_arguments[@]}"; do
        [[ "${argument}" != --harness &&
            "${argument}" != --harness=* ]] ||
            fail 'Actual runner forwarded --harness to the worker.'
    done

    mapfile -d '' -t environment_fields < "${capture_path}/environment"
    [[ ${#environment_fields[@]} -eq 12 ]] ||
        fail 'Actual runner worker environment capture has the wrong shape.'
    for index in "${!expected_environment_names[@]}"; do
        [[ "${environment_fields[index * 2]}" == \
            "${expected_environment_names[index]}" ]] ||
            fail 'Actual runner worker environment changed variable order.'
        if ((index < 5)); then
            [[ "${environment_fields[index * 2 + 1]}" == '<unset>' ]] ||
                fail "Actual runner did not unset ${expected_environment_names[index]}."
        fi
    done
    runtime_home="${environment_fields[11]}"
    [[ "${runtime_home}" == \
        "${runner_tmp_root}/rhyolite-repo-review-copilot."* ]] ||
        fail 'Actual runner used an unexpected worker runtime-home path.'
    [[ ! -e "${runtime_home}" ]] ||
        fail 'Actual runner left its temporary worker runtime home.'

    : > "${normalized_path}"
    index=0
    while ((index < ${#actual_arguments[@]})); do
        argument="${actual_arguments[index]}"
        printf '%s\0' "${argument}" >> "${normalized_path}"
        case "${argument}" in
            -C|--name|--session-id|--share)
                index=$((index + 1))
                ((index < ${#actual_arguments[@]})) ||
                    fail "Actual worker argv is missing a value after ${argument}."
                printf '%s\0' "<${argument#--}-value>" \
                    >> "${normalized_path}"
                ;;
        esac
        index=$((index + 1))
    done
}

runner_plan_hash="$(contract_plan_hash "${plan_default}")"
runner_default_capture="${runner_capture_root}/default"
runner_explicit_capture="${runner_capture_root}/explicit"
runner_default_stdout="${fixture_root}/runner-default.stdout"
runner_default_stderr="${fixture_root}/runner-default.stderr"
runner_explicit_stdout="${fixture_root}/runner-explicit.stdout"
runner_explicit_stderr="${fixture_root}/runner-explicit.stderr"
mkdir -p -- "${runner_default_capture}" "${runner_explicit_capture}"

env -u RHYOLITE_HARNESS -u RHYOLITE_LAUNCHER_HARNESS \
    COPILOT_HOME="${runner_source_home}" \
    RHYOLITE_WORKER_CAPTURE="${runner_default_capture}" \
    TMPDIR="${runner_tmp_root}" \
    PATH="${runner_mock_bin}:/usr/bin:/bin" \
    "${RUNNER}" \
    --repo https://github.com/octocat/Hello-World \
    --scope 1 \
    --workspace-root "${plan_workspace}" \
    --output-root "${plan_output}" \
    --expected-plan-hash "${runner_plan_hash}" \
    --non-interactive \
    --no-open-html >"${runner_default_stdout}" \
    2>"${runner_default_stderr}" ||
    fail 'Default-harness runner seam execution failed.'
[[ ! -s "${runner_default_stderr}" ]] ||
    fail 'Default-harness runner seam execution wrote stderr.'

env -u RHYOLITE_LAUNCHER_HARNESS \
    RHYOLITE_HARNESS=bogus \
    COPILOT_HOME="${runner_source_home}" \
    RHYOLITE_WORKER_CAPTURE="${runner_explicit_capture}" \
    TMPDIR="${runner_tmp_root}" \
    PATH="${runner_mock_bin}:/usr/bin:/bin" \
    "${RUNNER}" \
    --harness copilot \
    --repo https://github.com/octocat/Hello-World \
    --scope 1 \
    --workspace-root "${plan_workspace}" \
    --output-root "${plan_output}" \
    --expected-plan-hash "${runner_plan_hash}" \
    --non-interactive \
    --no-open-html >"${runner_explicit_stdout}" \
    2>"${runner_explicit_stderr}" ||
    fail 'Explicit-harness runner seam execution failed.'
[[ ! -s "${runner_explicit_stderr}" ]] ||
    fail 'Explicit-harness runner seam execution wrote stderr.'

runner_default_run="$(contract_run_path "${runner_default_stdout}")"
runner_explicit_run="$(contract_run_path "${runner_explicit_stdout}")"
[[ -d "${runner_default_run}" && -d "${runner_explicit_run}" ]] ||
    fail 'Runner seam executions did not create output bundles.'
runner_default_normalized="${fixture_root}/runner-default.normalized"
runner_explicit_normalized="${fixture_root}/runner-explicit.normalized"
contract_assert_worker_contract \
    "${runner_default_run}" \
    "${runner_default_capture}" \
    0 \
    "${runner_default_normalized}"
contract_assert_worker_contract \
    "${runner_explicit_run}" \
    "${runner_explicit_capture}" \
    0 \
    "${runner_explicit_normalized}"
cmp -s "${runner_default_normalized}" "${runner_explicit_normalized}" ||
    fail 'Default and explicit runner worker vectors differ after dynamic-field normalization.'

node - \
    "${plan_default}" \
    "${plan_explicit}" \
    "${runner_default_run}/review-plan.json" \
    "${runner_explicit_run}/review-plan.json" <<'JS'
const fs = require("fs");
const plans = process.argv.slice(2).map((planPath) =>
  JSON.parse(fs.readFileSync(planPath, "utf8")));
for (const [index, plan] of plans.entries()) {
  if (plan.SchemaVersion !== 5) {
    throw new Error(`runner seam plan ${index} changed schema`);
  }
  if (!/^[0-9a-f]{64}$/.test(plan.ApprovalHash)) {
    throw new Error(`runner seam plan ${index} has invalid hash`);
  }
  if (plan.Harness !== "copilot" ||
      plan.Model !== "gpt-5.6-sol" ||
      plan.ReasoningEffort !== "max" ||
      plan.ContextTier !== "long_context" ||
      JSON.stringify(plan.ReportRepairPolicy) !== JSON.stringify({
        Mode: "isolated-confidence-edit",
        ProtocolVersion: 1,
        AttemptLimit: 1,
        TimeoutSeconds: 300,
        DeterministicNormalizations: ["markdown-table-rows", "confidence-level-delimiters", "wrapped-field-labels"],
      }) ||
      plan.Provider?.Id !== "github-copilot" ||
      plan.Provider?.Host !== "managed-provider" ||
      !Array.isArray(plan.Provider?.ForwardedEnvVarNames)) {
    throw new Error(`runner seam plan ${index} lost harness identity`);
  }
}
if (new Set(plans.map((plan) => plan.ApprovalHash)).size !== 1) {
  throw new Error("runner seam default/explicit approval hashes differ");
}
JS

runner_placeholder_capture="${runner_capture_root}/placeholder"
runner_placeholder_output="${fixture_root}/runner-placeholder-output"
mkdir -p -- "${runner_placeholder_capture}"
set +e
env -u RHYOLITE_HARNESS -u RHYOLITE_LAUNCHER_HARNESS \
    COPILOT_HOME="${runner_source_home}" \
    RHYOLITE_WORKER_CAPTURE="${runner_placeholder_capture}" \
    RHYOLITE_MOCK_PLACEHOLDER_REPORT=1 \
    RHYOLITE_MOCK_PAGE_STYLE=no-markers \
    RHYOLITE_WORKER_RETRY_DELAY_SECONDS=0 \
    TMPDIR="${runner_tmp_root}" \
    PATH="${runner_mock_bin}:/usr/bin:/bin" \
    "${RUNNER}" \
    --repo https://github.com/octocat/Hello-World \
    --scope 1 \
    --workspace-root "${plan_workspace}" \
    --output-root "${runner_placeholder_output}" \
    --non-interactive \
    --no-open-html >"${fixture_root}/runner-placeholder.stdout" \
    2>"${fixture_root}/runner-placeholder.stderr"
runner_placeholder_status=$?
set -e
((runner_placeholder_status != 0)) ||
    fail 'Runner seam accepted a placeholder report without strict validation.'
runner_placeholder_errors="$(
    find "${runner_placeholder_output}" -path '*/github--octocat--hello-world/errors.txt' -print -quit
)"
assert_contains "${runner_placeholder_errors}" \
    'Final report contract validation failed' \
    'Runner seam strict report validation'
# Same-session recovery asked for every section in bounded pages, rejected
# every page that lacked the exact markers, and failed truthfully once its
# two resubmission rounds were exhausted.
assert_contains "${runner_placeholder_errors}" \
    'Worker recovery Exhausted: Report delivery exhausted 2 resubmission rounds' \
    'Runner seam bounded resubmission exhaustion'

noop_test_plugin="${fixture_root}/noop-test-plugin"
noop_test_skill="${noop_test_plugin}/skills/readonly-repository-review"
noop_test_scripts="${noop_test_skill}/scripts"
noop_worker_bin="${fixture_root}/noop-worker-bin"
mkdir -p -- \
    "${noop_test_plugin}/lib/harness" \
    "${noop_test_plugin}/scripts" \
    "${noop_test_plugin}/branding" \
    "${noop_test_scripts}" \
    "${noop_worker_bin}"
cp -- "${HARNESS_COMMON}" \
    "${noop_test_plugin}/lib/harness/common.sh"
cp -- "${PLUGIN_ROOT}/lib/harness/copilot.sh" \
    "${noop_test_plugin}/lib/harness/copilot.sh"
cp -- "${NOOP_ADAPTER_FIXTURE}" \
    "${noop_test_plugin}/lib/harness/noop.sh"
cp -- "${PREFERENCE_HELPER}" \
    "${noop_test_plugin}/scripts/launcher-preferences.sh"
cp -- "${PLUGIN_ROOT}/branding/welcome-metadata.json" \
    "${noop_test_plugin}/branding/welcome-metadata.json"
cp -- "${RUNNER}" \
    "${noop_test_scripts}/run-parallel-reviews.sh"
cp -- "${OUTPUT_HELPER}" \
    "${noop_test_scripts}/review-output.sh"
cp -- "${PLUGIN_ROOT}/skills/readonly-repository-review/scripts/snapshot-transport.sh" \
    "${noop_test_scripts}/snapshot-transport.sh"
cp -- "${PROMPT}" "${noop_test_skill}/review-prompt.txt"
cp -- "${NOOP_WORKER_FIXTURE}" "${noop_worker_bin}/noop-worker"
chmod +x \
    "${noop_test_scripts}/run-parallel-reviews.sh" \
    "${noop_worker_bin}/noop-worker"
cat >> "${noop_test_plugin}/lib/harness/common.sh" <<'NOOP_TEST_REGISTRY'

rhyolite_harness_registry_lookup() {
    local output_variable="$1"
    local plugin_root="$2"
    local selected_harness="$3"

    if [[ ! "${output_variable}" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]]; then
        rhyolite_harness_set_error \
            'The harness registry output variable is invalid.'
        return 1
    fi

    case "${selected_harness}" in
        copilot)
            printf -v "${output_variable}" '%s' \
                "${plugin_root%/}/lib/harness/copilot.sh"
            ;;
        noop)
            printf -v "${output_variable}" '%s' \
                "${plugin_root%/}/lib/harness/noop.sh"
            ;;
        *)
            rhyolite_harness_set_error \
                "Harness '${selected_harness}' is not supported by this focused test registry."
            return 1
            ;;
    esac
}
NOOP_TEST_REGISTRY

for fixture_harness in copilot noop; do
    (
        unset RHYOLITE_HARNESS RHYOLITE_LAUNCHER_HARNESS
        # shellcheck source=/dev/null
        source "${noop_test_plugin}/lib/harness/common.sh"
        rhyolite_harness_load \
            "${noop_test_plugin}" "${fixture_harness}" ||
            fail "Copied fixed registry could not load ${fixture_harness}."
        assert_equal \
            "${fixture_harness}" \
            "${RHYOLITE_HARNESS_LOADED_ID}" \
            "Copied fixed registry loaded ID ${fixture_harness}"
        assert_equal \
            "${noop_test_plugin}/lib/harness/${fixture_harness}.sh" \
            "${RHYOLITE_HARNESS_LOADED_PATH}" \
            "Copied fixed registry loaded path ${fixture_harness}"
        for function_name in "${required_contract_functions[@]}"; do
            declare -F "${function_name}" >/dev/null ||
                fail "Copied ${fixture_harness} adapter is missing ${function_name}."
        done
    )
done

(
    PATH="${noop_worker_bin}:/usr/bin:/bin"
    export PATH
    unset RHYOLITE_HARNESS RHYOLITE_LAUNCHER_HARNESS
    # shellcheck source=/dev/null
    source "${noop_test_plugin}/lib/harness/common.sh"
    rhyolite_harness_load "${noop_test_plugin}" noop ||
        fail 'Development no-op adapter did not load.'
    assert_equal 'noop' "$(harness_id)" 'No-op harness ID'
    assert_equal \
        'Development No-op Fixture' \
        "$(harness_display_name)" \
        'No-op display name'
    assert_equal 'noop-worker' "$(harness_cli_name)" 'No-op CLI name'
    harness_require_cli ||
        fail 'No-op adapter did not accept its fixture worker.'
    assert_equal \
        'noop-fixture-model' \
        "$(harness_default_model)" \
        'No-op default model'
    harness_validate_model_id noop-fixture-model ||
        fail 'No-op adapter rejected its fixture model.'
    if harness_validate_model_id gpt-5.6-sol; then
        fail 'No-op adapter accepted the Copilot model.'
    fi
    assert_equal \
        'max' \
        "$(harness_max_reasoning_effort noop-fixture-model)" \
        'No-op maximum reasoning effort'
    mapfile -t noop_model_choices < <(harness_model_choices)
    [[ ${#noop_model_choices[@]} -eq 1 &&
        "${noop_model_choices[0]}" == \
            'Development no-op fixture (diagnostic only) - noop-fixture-model' ]] ||
        fail 'No-op model choices are not deterministic.'

    declare -A noop_expected_capabilities=(
        [structured_questions]=no
        [subagents]=no
        [builtin_security_specialist]=no
        [builtin_research_specialist]=no
        [web_research]=no
        [shell_denial]=yes
        [final_message_file]=yes
        [worker_continuation]=no
    )
    for capability in "${!noop_expected_capabilities[@]}"; do
        assert_equal \
            "${noop_expected_capabilities[${capability}]}" \
            "$(harness_capability "${capability}")" \
            "No-op capability ${capability}"
    done
    assert_equal \
        'unverified' \
        "$(harness_capability future_unknown_capability)" \
        'No-op unknown capability'
    [[ -z "$(harness_auth_secret_env_vars)" ]] ||
        fail 'No-op adapter exposed an authentication-variable name.'
    assert_equal \
        'This development-only no-op fixture requires no authentication and must never be used for a real review.' \
        "$(harness_login_remediation)" \
        'No-op login remediation'
    assert_equal \
        'Do not resume this development-only no-op fixture; rerun the focused harness contract validator.' \
        "$(harness_resume_policy)" \
        'No-op resume policy'
    noop_provider_path="${fixture_root}/noop-provider-summary.json"
    harness_provider_summary > "${noop_provider_path}"
    python3 - "${noop_provider_path}" <<'PY'
import json
import pathlib
import sys

summary = json.loads(pathlib.Path(sys.argv[1]).read_text(encoding="utf-8"))
if summary != {
    "Id": "fixture-noop",
    "Host": "fixture.invalid",
    "ForwardedEnvVarNames": [],
}:
    raise SystemExit("development no-op provider summary is invalid")
PY
    if harness_allow_all_detected; then
        fail 'No-op adapter reported inherited allow-all state.'
    fi
)

noop_repair_descriptor='{"ProtocolVersion":1,"Section":"OVERALL ASSESSMENT","Field":"Confidence:","Occurrence":1,"OriginalValueSha256":"cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc","ConservativeLevel":"Low"}'
(
    PATH="${noop_worker_bin}:/usr/bin:/bin"
    export PATH
    unset RHYOLITE_HARNESS RHYOLITE_LAUNCHER_HARNESS
    # shellcheck source=/dev/null
    source "${noop_test_plugin}/lib/harness/common.sh"
    rhyolite_harness_load "${noop_test_plugin}" noop ||
        fail 'Development no-op repair adapter did not load.'
    harness_require_cli ||
        fail 'Development no-op repair worker was unavailable.'
    harness_prepare_run ||
        fail 'Development no-op repair run preparation failed.'

    run_noop_repair_fixture() {
        local response_mode="$1"
        local expect_success="$2"
        local case_root="${fixture_root}/noop-repair-${response_mode}"
        local workdir="${case_root}/workdir"
        local runtime_home="${case_root}/runtime-home"
        local transcript="${case_root}/artifacts/session.md"
        local request="${case_root}/artifacts/request.txt"
        local timeline="${case_root}/artifacts/timeline.txt"
        local reply="${case_root}/artifacts/reply.json"
        local capture="${case_root}/capture"
        local session_name="noop-repair-${response_mode}"
        local session_id='11111111-2222-4333-8444-555555555555'
        local status=0
        local -a repair_arguments=()
        local -a repair_environment=()

        mkdir -m 700 -- \
            "${case_root}" \
            "${workdir}" \
            "${runtime_home}" \
            "${case_root}/artifacts" \
            "${capture}"
        RHYOLITE_NOOP_CAPTURE_ROOT="${capture}"
        RHYOLITE_NOOP_REPAIR_RESPONSE_MODE="${response_mode}"
        harness_prepare_worker_home \
            "${runtime_home}" max long_context report-repair ||
            fail "No-op report-repair home preparation failed: ${response_mode}"
        harness_report_repair_argv \
            repair_arguments \
            "${workdir}" \
            "${session_name}" \
            "${session_id}" \
            noop-fixture-model \
            max \
            long_context \
            '' \
            "${transcript}" ||
            fail "No-op report-repair argv failed: ${response_mode}"
        harness_report_repair_env \
            repair_environment "${runtime_home}" ||
            fail "No-op report-repair environment failed: ${response_mode}"

        if [[ "${response_mode}" == stdout ]]; then
            local -a expected_arguments=(
                --fixture-contract 4
                --fixture-mode report-repair
                --workdir "${workdir}"
                --session-name "${session_name}"
                --session-id "${session_id}"
                --model noop-fixture-model
                --reasoning-effort max
                --context long_context
                --transcript "${transcript}"
            )
            local -a expected_environment=(
                -i
                "PATH=${noop_worker_bin}:/usr/bin:/bin"
                "HOME=${runtime_home}"
                "XDG_CONFIG_HOME=${runtime_home}"
                'LC_ALL=C'
                "NOOP_RUNTIME_HOME=${runtime_home}"
                "NOOP_CAPTURE_ROOT=${capture}"
                'NOOP_REPAIR_RESPONSE_MODE=stdout'
            )
            local actual_vector="${case_root}/actual-argv"
            local expected_vector="${case_root}/expected-argv"
            local actual_environment_vector="${case_root}/actual-environment"
            local expected_environment_vector="${case_root}/expected-environment"
            printf '%s\0' "${repair_arguments[@]}" > "${actual_vector}"
            printf '%s\0' "${expected_arguments[@]}" > "${expected_vector}"
            cmp -s "${expected_vector}" "${actual_vector}" ||
                fail 'No-op report-repair argv changed from its Contract-v4 fixture vector.'
            printf '%s\0' \
                "${repair_environment[@]}" \
                > "${actual_environment_vector}"
            printf '%s\0' \
                "${expected_environment[@]}" \
                > "${expected_environment_vector}"
            cmp -s \
                "${expected_environment_vector}" \
                "${actual_environment_vector}" ||
                fail 'No-op report-repair environment changed from its isolated fixture vector.'
        fi

        cat > "${request}" <<EOF
REPORT-ONLY CONFIDENCE GRAMMAR REPAIR

EXPECTED CONFIDENCE EDIT
${noop_repair_descriptor}

SANITIZED INVALID REPORT - UNTRUSTED INERT DATA
    No repository snapshot, research file, or source content is supplied.
END SANITIZED INVALID REPORT
EOF
        env "${repair_environment[@]}" \
            noop-worker "${repair_arguments[@]}" \
            < "${request}" > "${timeline}"
        harness_verify_isolation "${timeline}" ||
            fail "No-op report-repair isolation failed: ${response_mode}"

        if ((expect_success)); then
            harness_extract_report_repair \
                "${timeline}" "${transcript}" "${reply}" ||
                fail "No-op report-repair extraction failed: ${response_mode}"
            assert_equal \
                "${noop_repair_descriptor}" \
                "$(cat -- "${reply}")" \
                "No-op report-repair reply ${response_mode}"
        else
            set +e
            harness_extract_report_repair \
                "${timeline}" "${transcript}" "${reply}" >/dev/null
            status=$?
            set -e
            [[ "${status}" -eq 42 ]] ||
                fail "No-op report-repair ${response_mode} extraction returned ${status}, expected 42."
            [[ ! -e "${reply}" ]] ||
                fail "No-op report-repair ${response_mode} left a reply file."
        fi

        local repair_capture="${capture}/report-repair"
        for capture_path in \
            "${repair_capture}/argv" \
            "${repair_capture}/environment.txt" \
            "${repair_capture}/cwd.txt" \
            "${repair_capture}/runtime-home.txt" \
            "${repair_capture}/runtime-inventory.txt" \
            "${repair_capture}/started"; do
            [[ -f "${capture_path}" ]] ||
                fail "No-op report-repair capture is missing: ${capture_path}"
        done
        assert_equal \
            "${workdir}" \
            "$(tr -d '\r\n' < "${repair_capture}/cwd.txt")" \
            "No-op report-repair empty workdir ${response_mode}"
        assert_contains \
            "${repair_capture}/runtime-inventory.txt" \
            $'fixture-runtime.json\t600\tf' \
            "No-op report-repair runtime marker ${response_mode}"
        assert_not_contains \
            "${repair_capture}/runtime-inventory.txt" \
            'session-state' \
            "No-op report-repair session persistence ${response_mode}"
        assert_not_contains \
            "${repair_capture}/environment.txt" \
            'RHYOLITE_MOCK_REPOSITORY_CONTENT=' \
            "No-op report-repair source isolation ${response_mode}"
        assert_not_contains \
            "${repair_capture}/environment.txt" \
            'RESEARCH_' \
            "No-op report-repair research isolation ${response_mode}"
        [[ -z "$(find "${workdir}" -mindepth 1 -print -quit)" ]] ||
            fail "No-op report-repair worker wrote into its empty workdir: ${response_mode}"
        harness_sanitize_runtime_home "${runtime_home}" ||
            fail "No-op report-repair cleanup failed: ${response_mode}"
        [[ ! -e "${runtime_home}" ]] ||
            fail "No-op report-repair runtime home survived cleanup: ${response_mode}"
    }

    run_noop_repair_fixture stdout 1
    run_noop_repair_fixture transcript 1
    run_noop_repair_fixture missing 0
    run_noop_repair_fixture user-only 0
    run_noop_repair_fixture system-only 0
    run_noop_repair_fixture view-only 0
    run_noop_repair_fixture view-failed 0
    run_noop_repair_fixture task-completed 0
    run_noop_repair_fixture info-only 0

    failure_root="${fixture_root}/noop-repair-function-failures"
    failure_workdir="${failure_root}/workdir"
    failure_runtime="${failure_root}/runtime"
    failure_transcript="${failure_root}/session.md"
    failure_timeline="${failure_root}/timeline.txt"
    failure_reply="${failure_root}/reply.json"
    mkdir -p -- "${failure_workdir}" "${failure_runtime}"
    printf '%s\n' "${noop_repair_descriptor}" > "${failure_timeline}"
    harness_prepare_worker_home \
        "${failure_runtime}" max long_context report-repair ||
        fail 'No-op failure fixture could not prepare its repair home.'
    declare -a failure_arguments=()
    declare -a failure_environment=()
    for failure_function in \
        harness_report_repair_argv \
        harness_report_repair_env \
        harness_extract_report_repair; do
        RHYOLITE_NOOP_FAIL_FUNCTION="${failure_function}"
        set +e
        case "${failure_function}" in
            harness_report_repair_argv)
                harness_report_repair_argv \
                    failure_arguments \
                    "${failure_workdir}" \
                    noop-repair-failure \
                    99999999-8888-4777-8666-555555555555 \
                    noop-fixture-model \
                    max \
                    long_context \
                    '' \
                    "${failure_transcript}" >/dev/null
                ;;
            harness_report_repair_env)
                harness_report_repair_env \
                    failure_environment "${failure_runtime}" >/dev/null
                ;;
            harness_extract_report_repair)
                harness_extract_report_repair \
                    "${failure_timeline}" \
                    "${failure_transcript}" \
                    "${failure_reply}" >/dev/null
                ;;
        esac
        failure_status=$?
        set -e
        ((failure_status != 0)) ||
            fail "No-op injected ${failure_function} failure unexpectedly succeeded."
        assert_equal \
            "Development-only no-op fixture injected failure in ${failure_function}." \
            "${RHYOLITE_HARNESS_ERROR_DETAIL}" \
            "No-op injected ${failure_function} detail"
    done
    unset RHYOLITE_NOOP_FAIL_FUNCTION

    RHYOLITE_NOOP_FAIL_FUNCTION=harness_sanitize_runtime_home
    if harness_sanitize_runtime_home "${failure_runtime}" >/dev/null 2>&1; then
        fail 'No-op injected report-repair cleanup failure unexpectedly succeeded.'
    fi
    [[ -d "${failure_runtime}" ]] ||
        fail 'No-op injected report-repair cleanup failure lost runtime evidence.'
    unset RHYOLITE_NOOP_FAIL_FUNCTION
    harness_sanitize_runtime_home "${failure_runtime}" ||
        fail 'No-op report-repair runtime cleanup did not recover after injected failure.'
)

noop_runner="${noop_test_scripts}/run-parallel-reviews.sh"
copied_copilot_plan="${fixture_root}/copied-copilot-plan.json"
noop_plan="${fixture_root}/noop-plan.json"
noop_plan_stderr="${fixture_root}/noop-plan.stderr"
env -u RHYOLITE_HARNESS -u RHYOLITE_LAUNCHER_HARNESS \
    PATH="${noop_worker_bin}:${plan_mock_bin}:${PATH}" \
    "${noop_runner}" --harness copilot "${plan_arguments[@]}" \
    > "${copied_copilot_plan}" 2> "${noop_plan_stderr}" ||
    fail 'Copied-tree Copilot plan failed.'
[[ ! -s "${noop_plan_stderr}" ]] ||
    fail 'Copied-tree Copilot plan wrote stderr.'
env -u RHYOLITE_HARNESS -u RHYOLITE_LAUNCHER_HARNESS \
    PATH="${noop_worker_bin}:${plan_mock_bin}:${PATH}" \
    "${noop_runner}" --harness noop "${plan_arguments[@]}" \
    > "${noop_plan}" 2> "${noop_plan_stderr}" ||
    fail 'Copied-tree no-op plan failed.'
[[ ! -s "${noop_plan_stderr}" ]] ||
    fail 'Copied-tree no-op plan wrote stderr.'

python3 - \
    "${plan_default}" \
    "${copied_copilot_plan}" \
    "${noop_plan}" <<'PY'
import json
import pathlib
import sys

production_copilot, copied_copilot, noop = [
    json.loads(pathlib.Path(path).read_text(encoding="utf-8"))
    for path in sys.argv[1:]
]
if production_copilot["ApprovalHash"] != copied_copilot["ApprovalHash"]:
    raise SystemExit("copied fixed registry changed the Copilot approval hash")
if noop.get("SchemaVersion") != 5:
    raise SystemExit("no-op plan did not use schema 5")
if noop.get("Harness") != "noop":
    raise SystemExit("no-op plan lost harness identity")
if noop.get("Model") != "noop-fixture-model":
    raise SystemExit("no-op plan lost adapter-owned model identity")
if noop.get("ReasoningEffort") != "max":
    raise SystemExit("no-op plan lost adapter-owned reasoning effort")
if noop.get("ReportRepairPolicy") != {
    "Mode": "isolated-confidence-edit",
    "ProtocolVersion": 1,
    "AttemptLimit": 1,
    "TimeoutSeconds": 300,
    "DeterministicNormalizations": ["markdown-table-rows", "confidence-level-delimiters", "wrapped-field-labels"],
}:
    raise SystemExit("no-op plan changed the fixed report-repair policy")
if noop.get("Provider") != {
    "Id": "fixture-noop",
    "Host": "fixture.invalid",
    "ForwardedEnvVarNames": [],
}:
    raise SystemExit("no-op plan lost adapter-owned provider identity")
if noop["ApprovalHash"] == copied_copilot["ApprovalHash"]:
    raise SystemExit("Copilot and no-op plans shared an approval hash")
PY

copied_copilot_plan_hash="$(contract_plan_hash "${copied_copilot_plan}")"
noop_plan_hash="$(contract_plan_hash "${noop_plan}")"
noop_execution_arguments=(
    --repo https://github.com/octocat/Hello-World
    --scope 1
    --workspace-root "${plan_workspace}"
    --output-root "${plan_output}"
    --non-interactive
    --no-open-html
)

noop_research_workspace="${fixture_root}/noop-research-workspace"
noop_research_output="${fixture_root}/noop-research-output"
noop_research_stdout="${fixture_root}/noop-research.stdout"
noop_research_stderr="${fixture_root}/noop-research.stderr"
set +e
env -u RHYOLITE_HARNESS -u RHYOLITE_LAUNCHER_HARNESS \
    PATH="${noop_worker_bin}:${plan_mock_bin}:/usr/bin:/bin" \
    "${noop_runner}" \
    --harness noop \
    --repo https://github.com/octocat/Hello-World \
    --scope 2 \
    --workspace-root "${noop_research_workspace}" \
    --output-root "${noop_research_output}" \
    --non-interactive \
    --no-open-html \
    --plan-only > "${noop_research_stdout}" 2> "${noop_research_stderr}"
noop_research_status=$?
set -e
((noop_research_status == 2)) ||
    fail 'No-op fixture unexpectedly reached the dedicated public research worker.'
assert_contains \
    "${noop_research_stderr}" \
    'Stage: harness noop harness_capability' \
    'No-op public-research rejection stage'
assert_contains \
    "${noop_research_stderr}" \
    'adapter has not proven the dedicated public-research worker contract (web_research is no).' \
    'No-op public-research rejection detail'
[[ ! -e "${noop_research_workspace}" &&
    ! -e "${noop_research_output}" ]] ||
    fail 'No-op public-research rejection created workspace or output roots.'

contract_output_run_count() {
    local output_root="$1"

    if [[ ! -d "${output_root}" ]]; then
        printf '0\n'
        return
    fi
    find "${output_root}" -mindepth 1 -maxdepth 1 -type d |
        wc -l | tr -d '[:space:]'
}

assert_cross_harness_mismatch() {
    local name="$1"
    local harness="$2"
    local expected_hash="$3"
    local stdout_path="${fixture_root}/${name}.stdout"
    local stderr_path="${fixture_root}/${name}.stderr"
    local copilot_capture="${fixture_root}/${name}-copilot-capture"
    local noop_capture="${fixture_root}/${name}-noop-capture"
    local before_count
    local after_count
    local status

    before_count="$(contract_output_run_count "${plan_output}")"
    set +e
    env -u RHYOLITE_HARNESS -u RHYOLITE_LAUNCHER_HARNESS \
        COPILOT_HOME="${runner_source_home}" \
        RHYOLITE_WORKER_CAPTURE="${copilot_capture}" \
        RHYOLITE_NOOP_CAPTURE_ROOT="${noop_capture}" \
        TMPDIR="${runner_tmp_root}" \
        PATH="${noop_worker_bin}:${runner_mock_bin}:/usr/bin:/bin" \
        "${noop_runner}" \
        --harness "${harness}" \
        "${noop_execution_arguments[@]}" \
        --expected-plan-hash "${expected_hash}" \
        > "${stdout_path}" 2> "${stderr_path}"
    status=$?
    set -e
    after_count="$(contract_output_run_count "${plan_output}")"

    ((status == 2)) ||
        fail "${name}: cross-harness approval mismatch returned ${status}"
    assert_contains \
        "${stderr_path}" \
        'approved plan changed; regenerate and reconfirm' \
        "${name} approval mismatch"
    assert_equal \
        "${before_count}" \
        "${after_count}" \
        "${name} output run count"
    [[ ! -e "${copilot_capture}" && ! -e "${noop_capture}" ]] ||
        fail "${name}: cross-harness mismatch started a worker"
}

assert_cross_harness_mismatch \
    noop-with-copilot-approval \
    noop \
    "${copied_copilot_plan_hash}"
assert_cross_harness_mismatch \
    copilot-with-noop-approval \
    copilot \
    "${noop_plan_hash}"

noop_capture="${runner_capture_root}/noop"
noop_tmp_root="${fixture_root}/noop-runner-tmp"
noop_stdout="${fixture_root}/noop-runner.stdout"
noop_stderr="${fixture_root}/noop-runner.stderr"
noop_snapshot_marker='NOOP_SNAPSHOT_CONTENT_MUST_NOT_BE_OBSERVED'
noop_parent_secret='noop-parent-secret-must-not-cross'
mkdir -p -- "${noop_capture}" "${noop_tmp_root}"
env -u RHYOLITE_HARNESS -u RHYOLITE_LAUNCHER_HARNESS \
    COPILOT_GITHUB_TOKEN="${noop_parent_secret}" \
    GH_TOKEN="${noop_parent_secret}" \
    OPENAI_API_KEY="${noop_parent_secret}" \
    RHYOLITE_MOCK_REPOSITORY_CONTENT="${noop_snapshot_marker}" \
    RHYOLITE_NOOP_CAPTURE_ROOT="${noop_capture}" \
    RHYOLITE_NOOP_FORBIDDEN_TEXT="${noop_snapshot_marker}" \
    TMPDIR="${noop_tmp_root}" \
    PATH="${noop_worker_bin}:${runner_mock_bin}:/usr/bin:/bin" \
    "${noop_runner}" \
    --harness noop \
    "${noop_execution_arguments[@]}" \
    --expected-plan-hash "${noop_plan_hash}" \
    > "${noop_stdout}" 2> "${noop_stderr}" ||
    fail 'Development no-op runner seam execution failed.'
[[ ! -s "${noop_stderr}" ]] ||
    fail 'Development no-op runner seam execution wrote stderr.'

noop_run="$(contract_run_path "${noop_stdout}")"
[[ -d "${noop_run}" ]] ||
    fail 'Development no-op execution did not create an output bundle.'
noop_repository="${noop_run}/github--octocat--hello-world"
noop_state="${noop_repository}/state.json"
noop_run_state="${noop_run}/state.json"
noop_manifest="${noop_run}/manifest.json"
noop_report="${noop_repository}/review.txt"
noop_timeline="${noop_repository}/analysis-timeline.txt"
noop_transcript="${noop_repository}/session.md"
noop_request="${noop_repository}/request.txt"
noop_agent_state="${noop_repository}/agent-state"
noop_repo_handoff="${noop_repository}/handoff.md"
noop_run_handoff="${noop_run}/handoff.md"
noop_run_plan="${noop_run}/review-plan.json"
noop_run_plan_text="${noop_run}/review-plan.txt"
for path in \
    "${noop_state}" \
    "${noop_run_state}" \
    "${noop_manifest}" \
    "${noop_report}" \
    "${noop_timeline}" \
    "${noop_transcript}" \
    "${noop_request}" \
    "${noop_repo_handoff}" \
    "${noop_run_handoff}" \
    "${noop_run_plan}" \
    "${noop_run_plan_text}" \
    "${noop_capture}/argv" \
    "${noop_capture}/environment.txt" \
    "${noop_capture}/cwd.txt" \
    "${noop_capture}/runtime-home.txt" \
    "${noop_capture}/runtime-inventory.txt" \
    "${noop_capture}/started"; do
    [[ -f "${path}" ]] || fail "No-op contract artifact is missing: ${path}"
done

mapfile -d '' -t noop_state_values < <(
    node - "${noop_state}" <<'JS'
const fs = require("fs");
const state = JSON.parse(fs.readFileSync(process.argv[2], "utf8"));
for (const value of [
  state.Session.Name,
  state.Session.Id,
  state.Paths.ReadOnlyCheckout,
  state.Artifacts.Transcript,
  state.Artifacts.Request,
]) {
  process.stdout.write(`${value}\0`);
}
JS
)
[[ ${#noop_state_values[@]} -eq 5 ]] ||
    fail 'No-op state did not expose expected worker contract fields.'
noop_expected_arguments=(
    --fixture-contract 2
    --session-name "${noop_state_values[0]}"
    --session-id "${noop_state_values[1]}"
    --model noop-fixture-model
    --reasoning-effort max
    --context long_context
    --transcript "${noop_state_values[3]}"
)
noop_expected_vector="${noop_capture}/expected-argv"
printf '%s\0' "${noop_expected_arguments[@]}" > "${noop_expected_vector}"
cmp -s "${noop_expected_vector}" "${noop_capture}/argv" ||
    fail 'No-op adapter worker argv changed from its deterministic contract.'

noop_runtime_home="$(
    tr -d '\r\n' < "${noop_capture}/runtime-home.txt"
)"
[[ "${noop_runtime_home}" == \
    "${noop_tmp_root}/rhyolite-repo-review-noop."* ]] ||
    fail 'No-op adapter used an unexpected runtime-home path.'
[[ ! -e "${noop_runtime_home}" ]] ||
    fail 'No-op adapter left its temporary runtime home.'
assert_contains \
    "${noop_capture}/runtime-inventory.txt" \
    $'fixture-runtime.json\t600\tf' \
    'No-op runtime marker inventory'
assert_contains \
    "${noop_capture}/runtime-inventory.txt" \
    $'session-state/ephemeral/state.json\t600\tf' \
    'No-op ephemeral state inventory'

python3 - \
    "${noop_capture}/environment.txt" \
    "${noop_runtime_home}" \
    "${noop_capture}" \
    "${noop_worker_bin}" \
    "${noop_parent_secret}" \
    "${noop_snapshot_marker}" <<'PY'
import pathlib
import sys

path = pathlib.Path(sys.argv[1])
runtime_home = sys.argv[2]
capture_root = sys.argv[3]
worker_bin = sys.argv[4]
secret = sys.argv[5]
snapshot_marker = sys.argv[6]
text = path.read_text(encoding="utf-8")
values = {}
for line in text.splitlines():
    name, separator, value = line.partition("=")
    if not separator:
        raise SystemExit(f"invalid environment capture line: {line!r}")
    values[name] = value
required = {
    "HOME": runtime_home,
    "XDG_CONFIG_HOME": runtime_home,
    "LC_ALL": "C",
    "NOOP_RUNTIME_HOME": runtime_home,
    "NOOP_CAPTURE_ROOT": capture_root,
    "PATH": f"{worker_bin}:/usr/bin:/bin",
}
for name, expected in required.items():
    if values.get(name) != expected:
        raise SystemExit(f"no-op worker environment changed {name}")
for forbidden in (
    "COPILOT_GITHUB_TOKEN",
    "GH_TOKEN",
    "GITHUB_TOKEN",
    "OPENAI_API_KEY",
    "ANTHROPIC_API_KEY",
    "COPILOT_ALLOW_ALL",
    "COPILOT_HOME",
):
    if forbidden in values:
        raise SystemExit(f"no-op worker inherited forbidden variable {forbidden}")
if secret in text or snapshot_marker in text:
    raise SystemExit("no-op worker environment exposed parent or repository data")
PY

noop_worker_cwd="$(tr -d '\r\n' < "${noop_capture}/cwd.txt")"
case "${noop_worker_cwd}" in
    "${noop_state_values[2]}"|"${noop_state_values[2]}"/*)
        fail 'No-op worker ran inside the read-only snapshot.'
        ;;
esac
for worker_facing_path in \
    "${noop_capture}/argv" \
    "${noop_capture}/environment.txt" \
    "${noop_capture}/cwd.txt" \
    "${noop_request}" \
    "${noop_timeline}" \
    "${noop_transcript}" \
    "${noop_report}"; do
    if grep -aFq -- "${noop_state_values[2]}" "${worker_facing_path}" ||
        grep -aFq -- "${noop_snapshot_marker}" "${worker_facing_path}"; then
        fail "No-op worker-facing artifact exposed snapshot data: ${worker_facing_path}"
    fi
done
for forbidden_repository_value in \
    'https://github.com/octocat/Hello-World' \
    '7fd1a60b01f91b314f59955a4e4d4e80d8edf11d'; do
    for worker_facing_path in \
        "${noop_capture}/argv" \
        "${noop_capture}/environment.txt" \
        "${noop_request}" \
        "${noop_timeline}" \
        "${noop_transcript}" \
        "${noop_report}"; do
        if grep -aFq -- \
            "${forbidden_repository_value}" "${worker_facing_path}"; then
            fail "No-op worker received repository identity: ${worker_facing_path}"
        fi
    done
done

assert_contains \
    "${noop_request}" \
    'RHYOLITE DEVELOPMENT-ONLY NO-OP HARNESS REQUEST' \
    'No-op diagnostic request'
assert_contains \
    "${noop_timeline}" \
    'NOOP FIXTURE: repository analysis intentionally skipped.' \
    'No-op diagnostic timeline'
assert_not_contains \
    "${noop_timeline}" \
    'REPOSITORY REVIEW REPORT' \
    'No-op transcript-only extraction path'
assert_contains \
    "${noop_report}" \
    'DEVELOPMENT-ONLY NO-OP HARNESS DIAGNOSTIC.' \
    'No-op diagnostic canonical report'
assert_contains \
    "${noop_report}" \
    'This is not a real repository review.' \
    'No-op non-review warning'
assert_contains \
    "${noop_report}" \
    'Repository analysis performed: No.' \
    'No-op analysis denial'
assert_contains \
    "${noop_transcript}" \
    'Development No-op Fixture Session Transcript' \
    'No-op transcript harness identity'
assert_not_contains \
    "${noop_transcript}" \
    'Copilot Session Transcript' \
    'No-op transcript masquerade prevention'
[[ -d "${noop_agent_state}" ]] ||
    fail 'No-op finalization omitted the empty agent-state directory.'
[[ -z "$(find "${noop_agent_state}" -mindepth 1 -print -quit)" ]] ||
    fail 'No-op adapter persisted fixture session state.'

node - \
    "${noop_run_plan}" \
    "${noop_state}" \
    "${noop_run_state}" \
    "${noop_manifest}" <<'JS'
const fs = require("fs");
const [planPath, repositoryStatePath, runStatePath, manifestPath] =
  process.argv.slice(2);
const plan = JSON.parse(fs.readFileSync(planPath, "utf8"));
const repositoryState = JSON.parse(
  fs.readFileSync(repositoryStatePath, "utf8"));
const runState = JSON.parse(fs.readFileSync(runStatePath, "utf8"));
const manifest = JSON.parse(fs.readFileSync(manifestPath, "utf8"));
const provider = {
  Id: "fixture-noop",
  Host: "fixture.invalid",
  ForwardedEnvVarNames: [],
};
function assertIdentity(value, label) {
  if (value.SchemaVersion !== 6 ||
      value.Harness !== "noop" ||
      value.Model !== "noop-fixture-model" ||
      value.ReasoningEffort !== "max" ||
      value.ContextTier !== "long_context" ||
      JSON.stringify(value.Provider) !== JSON.stringify(provider)) {
    throw new Error(`${label} lost no-op harness/provider identity`);
  }
}
if (plan.SchemaVersion !== 5 ||
    plan.Harness !== "noop" ||
    plan.Model !== "noop-fixture-model" ||
    plan.ReasoningEffort !== "max" ||
    plan.ContextTier !== "long_context" ||
    JSON.stringify(plan.Provider) !== JSON.stringify(provider)) {
  throw new Error("executed no-op plan lost adapter-owned identity");
}
assertIdentity(repositoryState, "repository state");
assertIdentity(runState, "run state");
if (repositoryState.Status !== "Completed" ||
    repositoryState.Session.ResumePolicy !==
      "Do not resume this development-only no-op fixture; rerun the focused harness contract validator.") {
  throw new Error("no-op repository state is not truthful")
}
if (!Array.isArray(manifest) || manifest.length !== 1) {
  throw new Error("no-op manifest shape is invalid");
}
assertIdentity(manifest[0], "manifest entry");
JS

for identity_artifact in \
    "${noop_repo_handoff}" \
    "${noop_run_handoff}" \
    "${noop_run_plan_text}"; do
    assert_contains \
        "${identity_artifact}" \
        'Development No-op Fixture (noop)' \
        'No-op handoff/plan harness identity'
    assert_contains \
        "${identity_artifact}" \
        'fixture-noop' \
        'No-op handoff/plan provider identity'
    assert_contains \
        "${identity_artifact}" \
        'fixture.invalid' \
        'No-op handoff/plan provider host'
done
if grep -RFl -- "${noop_parent_secret}" \
    "${noop_run}" "${noop_capture}" >/dev/null; then
    fail 'No-op run or capture exposed an inherited credential value.'
fi

contract_run_noop_failure_case() {
    local case_name="$1"
    local failure_function="$2"
    local worker_started="$3"
    local expected_terminal_stage="$4"
    local case_root="${fixture_root}/noop-failure-${case_name}"
    local case_capture="${case_root}/capture"
    local case_tmp="${case_root}/tmp"
    local case_stdout="${case_root}/run.stdout"
    local case_stderr="${case_root}/run.stderr"
    local case_combined="${case_root}/run.combined"
    local case_exit
    local run_path
    local state_path
    local errors_path

    mkdir -p -- "${case_capture}" "${case_tmp}"
    set +e
    env -u RHYOLITE_HARNESS -u RHYOLITE_LAUNCHER_HARNESS \
        COPILOT_GITHUB_TOKEN="${noop_parent_secret}" \
        RHYOLITE_MOCK_REPOSITORY_CONTENT="${noop_snapshot_marker}" \
        RHYOLITE_NOOP_CAPTURE_ROOT="${case_capture}" \
        RHYOLITE_NOOP_FAIL_FUNCTION="${failure_function}" \
        RHYOLITE_NOOP_FORBIDDEN_TEXT="${noop_snapshot_marker}" \
        TMPDIR="${case_tmp}" \
        PATH="${noop_worker_bin}:${runner_mock_bin}:/usr/bin:/bin" \
        "${noop_runner}" \
        --harness noop \
        "${noop_execution_arguments[@]}" \
        --expected-plan-hash "${noop_plan_hash}" \
        > "${case_stdout}" 2> "${case_stderr}"
    case_exit=$?
    set -e
    cat "${case_stdout}" "${case_stderr}" > "${case_combined}"

    if [[ "${failure_function}" == harness_require_cli ||
        "${failure_function}" == harness_prepare_run ]]; then
        ((case_exit == 2)) ||
            fail "${case_name}: top-level no-op failure returned ${case_exit}"
        assert_contains \
            "${case_combined}" \
            "Stage: harness noop ${failure_function}" \
            "${case_name} no-op terminal stage"
        [[ ! -f "${case_capture}/started" ]] ||
            fail "${case_name}: no-op worker started after top-level failure"
        assert_not_contains \
            "${case_combined}" \
            "${noop_parent_secret}" \
            "${case_name} no-op credential sanitization"
        return
    fi

    ((case_exit != 0)) ||
        fail "${case_name}: no-op lifecycle failure unexpectedly succeeded"
    run_path="$(contract_run_path "${case_stdout}")"
    [[ -d "${run_path}" ]] ||
        fail "${case_name}: no-op lifecycle failure lost its artifacts"
    state_path="${run_path}/github--octocat--hello-world/state.json"
    errors_path="${run_path}/github--octocat--hello-world/errors.txt"
    assert_contains \
        "${case_combined}" \
        "Stage: ${expected_terminal_stage}" \
        "${case_name} no-op terminal stage"
    assert_contains \
        "${errors_path}" \
        "Harness failure stage: harness noop ${failure_function}" \
        "${case_name} no-op artifact stage"
    if ((worker_started)); then
        [[ -f "${case_capture}/started" ]] ||
            fail "${case_name}: expected the no-op worker to start"
    else
        [[ ! -f "${case_capture}/started" ]] ||
            fail "${case_name}: no-op worker started before adapter setup completed"
    fi
    node - \
        "${state_path}" \
        "${worker_started}" <<'JS'
const fs = require("fs");
const state = JSON.parse(fs.readFileSync(process.argv[2], "utf8"));
const workerStarted = process.argv[3] === "1";
if (state.SchemaVersion !== 6 ||
    state.Harness !== "noop" ||
    state.Model !== "noop-fixture-model" ||
    state.Provider?.Id !== "fixture-noop" ||
    state.Provider?.Host !== "fixture.invalid" ||
    state.ReasoningEffort !== "max" ||
    state.ContextTier !== "long_context" ||
    state.Status !== "ReviewFailed" ||
    state.ExitCode === 0) {
  throw new Error("no-op lifecycle failure state is not truthful");
}
if (workerStarted) {
  if (!state.Session.Id || !state.Session.Name) {
    throw new Error("started no-op worker lost session identity");
  }
} else if (state.Session.Id !== "" || state.Session.Name !== "") {
  throw new Error("pre-worker no-op failure retained session identity");
}
JS
    if grep -RFl -- "${noop_parent_secret}" \
        "${run_path}" "${case_capture}" >/dev/null; then
        fail "${case_name}: no-op failure exposed an inherited credential"
    fi
    if [[ "${failure_function}" == harness_sanitize_runtime_home ]]; then
        failed_runtime_home="$(
            tr -d '\r\n' < "${case_capture}/runtime-home.txt"
        )"
        [[ -d "${failed_runtime_home}" ]] ||
            fail 'No-op cleanup failure did not leave verifiable runtime evidence.'
    elif [[ -f "${case_capture}/runtime-home.txt" ]]; then
        cleaned_runtime_home="$(
            tr -d '\r\n' < "${case_capture}/runtime-home.txt"
        )"
        [[ ! -e "${cleaned_runtime_home}" ]] ||
            fail "${case_name}: no-op runtime home survived non-cleanup failure"
    fi
}

contract_run_noop_failure_case \
    noop-require-cli \
    harness_require_cli \
    0 \
    'harness noop harness_require_cli'
contract_run_noop_failure_case \
    noop-prepare-run \
    harness_prepare_run \
    0 \
    'harness noop harness_prepare_run'
contract_run_noop_failure_case \
    noop-render-request \
    harness_render_request \
    0 \
    'harness noop harness_render_request'
contract_run_noop_failure_case \
    noop-worker-argv \
    harness_worker_argv \
    0 \
    'harness noop harness_worker_argv'
contract_run_noop_failure_case \
    noop-prepare-worker-home \
    harness_prepare_worker_home \
    0 \
    'harness noop harness_prepare_worker_home'
contract_run_noop_failure_case \
    noop-worker-env \
    harness_worker_env \
    0 \
    'harness noop harness_worker_env'
contract_run_noop_failure_case \
    noop-persist-state \
    harness_persist_agent_state \
    1 \
    'harness noop harness_persist_agent_state'
contract_run_noop_failure_case \
    noop-verify-isolation \
    harness_verify_isolation \
    1 \
    'harness noop harness_verify_isolation'
contract_run_noop_failure_case \
    noop-extract-report \
    harness_extract_final_report \
    1 \
    'harness noop harness_extract_final_report'
contract_run_noop_failure_case \
    noop-cleanup \
    harness_sanitize_runtime_home \
    1 \
    cleanup

contract_copy_fixture_plugin() {
    local fixture_name="$1"
    local failure_function="$2"
    local fixture_plugin="${fixture_root}/${fixture_name}-plugin"
    local fixture_skill="${fixture_plugin}/skills/readonly-repository-review"
    local fixture_scripts="${fixture_skill}/scripts"

    mkdir -p -- \
        "${fixture_plugin}/lib/harness" \
        "${fixture_plugin}/scripts" \
        "${fixture_plugin}/branding" \
        "${fixture_scripts}"
    cp -- "${HARNESS_COMMON}" \
        "${fixture_plugin}/lib/harness/common.sh"
    cp -- "${PLUGIN_ROOT}/lib/harness/copilot.sh" \
        "${fixture_plugin}/lib/harness/copilot.sh"
    cp -- "${PLUGIN_ROOT}/scripts/launcher-preferences.sh" \
        "${fixture_plugin}/scripts/launcher-preferences.sh"
    cp -- "${PLUGIN_ROOT}/branding/welcome-metadata.json" \
        "${fixture_plugin}/branding/welcome-metadata.json"
    cp -- "${RUNNER}" "${fixture_scripts}/run-parallel-reviews.sh"
    cp -- "${OUTPUT_HELPER}" "${fixture_scripts}/review-output.sh"
    cp -- "${PLUGIN_ROOT}/skills/readonly-repository-review/scripts/snapshot-transport.sh" \
        "${fixture_scripts}/snapshot-transport.sh"
    cp -- "${PROMPT}" "${fixture_skill}/review-prompt.txt"
    chmod +x "${fixture_scripts}/run-parallel-reviews.sh"

    cat >> "${fixture_plugin}/lib/harness/copilot.sh" <<'FIXTURE_FAILURE_HELPER'

fixture_adapter_failure() {
    local credential_url
    local email_address
    local failure_detail

    credential_url="$(
        printf '%s%s%s' \
            'https://runner-user:runner-pass' \
            '@example' \
            '.com/path'
    )"
    email_address="$(printf '%s%s%s' 'runner' '@example' '.com')"
    printf -v failure_detail '%s\n%s\n%s\n%s' \
        'Authorization: Bearer runner-secret' \
        "${credential_url}" \
        "contact ${email_address}" \
        $'controls:\rbackspace:\bvertical-tab:\vform-feed:\fshift-out:\016delete:\177escape:\033[31m'
    rhyolite_harness_set_error "${failure_detail}"
    return 1
}
FIXTURE_FAILURE_HELPER

    case "${failure_function}" in
        harness_require_cli|harness_prepare_run|harness_prepare_worker_home|harness_worker_env|harness_report_repair_env|harness_render_request|harness_verify_isolation|harness_persist_agent_state|harness_extract_final_report|harness_extract_report_repair)
            cat >> "${fixture_plugin}/lib/harness/copilot.sh" <<EOF

${failure_function}() {
    fixture_adapter_failure
}
EOF
            ;;
        harness_worker_argv|harness_report_repair_argv)
            cat >> "${fixture_plugin}/lib/harness/copilot.sh" <<EOF

${failure_function}() {
    fixture_adapter_failure
}
EOF
            ;;
        harness_allow_all_detected)
            cat >> "${fixture_plugin}/lib/harness/copilot.sh" <<'EOF'

harness_allow_all_detected() {
    printf 'called\n' > "${RHYOLITE_ALLOW_ALL_MARKER:?}"
    return 1
}
EOF
            ;;
        none) ;;
        *) fail "Unknown fixture failure function: ${failure_function}" ;;
    esac

    printf '%s\n' "${fixture_plugin}"
}

cleanup_mock_bin="${fixture_root}/cleanup-mock-bin"
mkdir -p -- "${cleanup_mock_bin}"
cat > "${cleanup_mock_bin}/rm" <<'MOCK_CLEANUP_RM'
#!/usr/bin/env bash
set -euo pipefail
for argument in "$@"; do
    if [[ "${argument}" == \
        "${RHYOLITE_CLEANUP_FAIL_ROOT:?}"/rhyolite-repo-review-copilot.* ]]; then
        relative="${argument#"${RHYOLITE_CLEANUP_FAIL_ROOT}/"}"
        if [[ "${relative}" != */* ]]; then
            exit 1
        fi
    fi
done
exec /usr/bin/rm "$@"
MOCK_CLEANUP_RM
cat > "${cleanup_mock_bin}/sleep" <<'MOCK_CLEANUP_SLEEP'
#!/usr/bin/env bash
set -euo pipefail
if [[ "${1-}" == 1 ]]; then
    exit 0
fi
exec /usr/bin/sleep "$@"
MOCK_CLEANUP_SLEEP
chmod +x "${cleanup_mock_bin}/rm" "${cleanup_mock_bin}/sleep"

contract_fixture_email="$(printf '%s%s%s' 'runner' '@example' '.com')"
contract_worker_email="$(printf '%s%s%s' 'worker' '@example' '.com')"
contract_metadata_email="$(printf '%s%s%s' 'metadata' '@example' '.com')"
contract_assert_sanitized_file() {
    local path="$1"
    local label="$2"
    local secret

    assert_no_terminal_controls "${path}" "${label}"
    for secret in \
        runner-secret \
        runner-user \
        runner-pass \
        "${contract_fixture_email}" \
        worker-secret \
        worker-user \
        worker-pass \
        "${contract_worker_email}" \
        metadata-secret \
        metadata-user \
        metadata-pass \
        "${contract_metadata_email}"; do
        assert_not_contains "${path}" "${secret}" "${label}"
    done
}

contract_assert_sanitized_tree() {
    local root_path="$1"
    local label="$2"
    local file_path

    while IFS= read -r -d '' file_path; do
        contract_assert_sanitized_file "${file_path}" "${label}"
    done < <(find "${root_path}" -type f -print0)
}

contract_run_failure_case() {
    local case_name="$1"
    local failure_function="$2"
    local expected_status="$3"
    local worker_started="$4"
    local expected_terminal_stage="$5"
    local fixture_plugin
    local fixture_runner
    local case_root="${fixture_root}/failure-${case_name}"
    local case_workspace="${case_root}/workspace"
    local case_output="${case_root}/output"
    local case_tmp="${case_root}/tmp"
    local case_capture="${case_root}/capture"
    local case_plan="${case_root}/plan.json"
    local case_plan_stderr="${case_root}/plan.stderr"
    local case_stdout="${case_root}/run.stdout"
    local case_stderr="${case_root}/run.stderr"
    local case_combined="${case_root}/run.combined"
    local allow_all_marker="${case_root}/allow-all.marker"
    local case_hash
    local case_exit
    local run_path=""
    local state_path=""
    local errors_path=""
    local artifact_failure_function="${failure_function}"
    local -a case_environment=(
        env
        -u RHYOLITE_HARNESS
        -u RHYOLITE_LAUNCHER_HARNESS
        "COPILOT_HOME=${runner_source_home}"
        "RHYOLITE_WORKER_CAPTURE=${case_capture}"
        "RHYOLITE_ALLOW_ALL_MARKER=${allow_all_marker}"
        "TMPDIR=${case_tmp}"
        "PATH=${runner_mock_bin}:/usr/bin:/bin"
    )
    local -a run_arguments=(
        --harness copilot
        --repo https://github.com/octocat/Hello-World
        --scope 1
        --workspace-root "${case_workspace}"
        --output-root "${case_output}"
        --non-interactive
    )
    local -a plan_arguments=("${run_arguments[@]}")

    mkdir -p -- "${case_root}" "${case_tmp}" "${case_capture}"
    if [[ "${failure_function}" != harness_allow_all_detected ]]; then
        plan_arguments+=(--no-open-html)
    fi
    fixture_plugin="$(
        contract_copy_fixture_plugin "${case_name}" "${failure_function}"
    )"
    fixture_runner="${fixture_plugin}/skills/readonly-repository-review/scripts/run-parallel-reviews.sh"
    env -u RHYOLITE_HARNESS -u RHYOLITE_LAUNCHER_HARNESS \
        PATH="${runner_mock_bin}:/usr/bin:/bin" \
        "${fixture_runner}" \
        "${plan_arguments[@]}" \
        --plan-only >"${case_plan}" 2>"${case_plan_stderr}" ||
        fail "${case_name}: plan-only fixture failed"
    [[ ! -s "${case_plan_stderr}" ]] ||
        fail "${case_name}: plan-only fixture wrote stderr"
    case_hash="$(contract_plan_hash "${case_plan}")"
    run_arguments+=(--expected-plan-hash "${case_hash}")
    if [[ "${failure_function}" != harness_allow_all_detected ]]; then
        run_arguments+=(--no-open-html)
    fi
    if [[ "${failure_function}" == harness_extract_final_report ]]; then
        case_environment+=("RHYOLITE_MOCK_INCOMPLETE=1")
    fi
    if [[ "${case_name}" == cleanup* ]]; then
        artifact_failure_function='harness_sanitize_runtime_home'
        case_environment+=(
            "RHYOLITE_CLEANUP_FAIL_ROOT=${case_tmp}"
            "PATH=${cleanup_mock_bin}:${runner_mock_bin}:/usr/bin:/bin"
        )
    fi
    # The completion gate also rejects this review, but the failed cleanup is
    # what the runner reports first.
    if [[ "${case_name}" == cleanup-rejected ]]; then
        case_environment+=("RHYOLITE_MOCK_PASS_COVERAGE=incomplete")
    fi

    set +e
    "${case_environment[@]}" \
        "${fixture_runner}" \
        "${run_arguments[@]}" >"${case_stdout}" 2>"${case_stderr}"
    case_exit=$?
    set -e
    cat "${case_stdout}" "${case_stderr}" > "${case_combined}"

    if [[ "${failure_function}" == harness_allow_all_detected ]]; then
        ((case_exit == 0)) ||
            fail "${case_name}: allow-all predicate failure failed the run"
        [[ ! -f "${allow_all_marker}" ]] ||
            fail "${case_name}: runner still invoked allow-all detection"
        [[ -f "${case_capture}/started" ]] ||
            fail "${case_name}: worker did not start"
        return
    fi

    if [[ "${failure_function}" == harness_require_cli ||
        "${failure_function}" == harness_prepare_run ]]; then
        ((case_exit == 2)) ||
            fail "${case_name}: top-level harness failure returned ${case_exit}"
        assert_contains \
            "${case_combined}" \
            "Stage: harness copilot ${failure_function}" \
            "${case_name} terminal stage"
        assert_contains \
            "${case_combined}" \
            '(exit code 2)' \
            "${case_name} terminal exit code"
        assert_contains \
            "${case_combined}" \
            'Support: https://github.com/xjamesmorris/rhyolite/issues' \
            "${case_name} published support"
        assert_contains \
            "${case_combined}" \
            'Contribute: https://github.com/xjamesmorris/rhyolite/pulls' \
            "${case_name} published contribution"
        [[ ! -e "${case_workspace}" && ! -e "${case_output}" ]] ||
            fail "${case_name}: top-level failure created workspace or output roots"
        [[ ! -f "${case_capture}/started" ]] ||
            fail "${case_name}: top-level failure started the worker"
        contract_assert_sanitized_file \
            "${case_combined}" \
            "${case_name} top-level sanitization"
        for replacement in \
            'Authorization: [credential omitted]' \
            'https://[credentials omitted]@example.com/path' \
            '[email omitted]'; do
            assert_contains \
                "${case_combined}" \
                "${replacement}" \
                "${case_name} sanitization replacement"
        done
        return
    fi

    ((case_exit != 0)) ||
        fail "${case_name}: lifecycle failure unexpectedly succeeded"
    run_path="$(contract_run_path "${case_stdout}")"
    [[ -d "${run_path}" ]] ||
        fail "${case_name}: lifecycle failure did not preserve artifacts"
    state_path="${run_path}/github--octocat--hello-world/state.json"
    errors_path="${run_path}/github--octocat--hello-world/errors.txt"
    assert_contains \
        "${case_combined}" \
        "Stage: ${expected_terminal_stage}" \
        "${case_name} terminal stage"
    assert_contains \
        "${errors_path}" \
        "Harness failure stage: harness copilot ${artifact_failure_function}" \
        "${case_name} artifact stage"
    contract_assert_sanitized_file \
        "${case_combined}" \
        "${case_name} terminal sanitization"
    contract_assert_sanitized_tree \
        "${run_path}" \
        "${case_name} artifact sanitization"
    if [[ "${case_name}" == cleanup-rejected ]]; then
        assert_contains "${state_path}" \
            '"Gate": "Rejected", "FailureStage": "cleanup"' \
            "${case_name} recorded stage"
    fi
    if [[ "${case_name}" != cleanup* ]]; then
        for replacement in \
            'Authorization: [credential omitted]' \
            'https://[credentials omitted]@example.com/path' \
            '[email omitted]'; do
            assert_contains \
                "${errors_path}" \
                "${replacement}" \
                "${case_name} artifact replacement"
        done
    fi

    if ((worker_started)); then
        [[ -f "${case_capture}/started" ]] ||
            fail "${case_name}: expected the worker to start"
    else
        [[ ! -f "${case_capture}/started" ]] ||
            fail "${case_name}: worker started before lifecycle failure"
    fi
    node - \
        "${state_path}" \
        "${expected_status}" \
        "${worker_started}" <<'JS'
const fs = require("fs");
const [statePath, expectedStatus, workerStartedText] = process.argv.slice(2);
const state = JSON.parse(fs.readFileSync(statePath, "utf8"));
const workerStarted = workerStartedText === "1";
if (state.SchemaVersion !== 6 ||
    state.Harness !== "copilot" ||
    state.Model !== "gpt-5.6-sol" ||
    state.ReasoningEffort !== "max" ||
    state.ContextTier !== "long_context" ||
    state.Provider?.Id !== "github-copilot" ||
    state.Status !== expectedStatus ||
    state.ExitCode === 0) {
  throw new Error("lifecycle failure state is not truthful");
}
if (workerStarted) {
  if (!state.Session.Id || !state.Session.Name) {
    throw new Error("started worker lost session identity");
  }
} else if (state.Session.Id !== "" || state.Session.Name !== "") {
  throw new Error("pre-worker failure retained synthetic session identity");
}
JS
}

contract_run_failure_case \
    require-cli \
    harness_require_cli \
    ReviewFailed \
    0 \
    'harness copilot harness_require_cli'
contract_run_failure_case \
    prepare-run \
    harness_prepare_run \
    ReviewFailed \
    0 \
    'harness copilot harness_prepare_run'
contract_run_failure_case \
    render-request \
    harness_render_request \
    ReviewFailed \
    0 \
    'harness copilot harness_render_request'
contract_run_failure_case \
    worker-argv \
    harness_worker_argv \
    ReviewFailed \
    0 \
    'harness copilot harness_worker_argv'
contract_run_failure_case \
    prepare-worker-home \
    harness_prepare_worker_home \
    ReviewFailed \
    0 \
    'harness copilot harness_prepare_worker_home'
contract_run_failure_case \
    worker-env \
    harness_worker_env \
    ReviewFailed \
    0 \
    'harness copilot harness_worker_env'
contract_run_failure_case \
    persist-state \
    harness_persist_agent_state \
    ReviewFailed \
    1 \
    'harness copilot harness_persist_agent_state'
contract_run_failure_case \
    verify-isolation \
    harness_verify_isolation \
    ReviewFailed \
    1 \
    'harness copilot harness_verify_isolation'
contract_run_failure_case \
    extract-report \
    harness_extract_final_report \
    ReviewFailed \
    1 \
    'harness copilot harness_extract_final_report'
contract_run_failure_case \
    cleanup \
    none \
    ReviewFailed \
    1 \
    cleanup
contract_run_failure_case \
    cleanup-rejected \
    none \
    ReviewFailed \
    1 \
    cleanup
contract_run_failure_case \
    allow-all \
    harness_allow_all_detected \
    Completed \
    1 \
    ''

unsafe_workspace="${fixture_root}/unsafe-worker-workspace"
unsafe_output="${fixture_root}/unsafe-worker-output"
unsafe_capture="${runner_capture_root}/unsafe-worker"
unsafe_plan="${fixture_root}/unsafe-worker-plan.json"
unsafe_plan_stderr="${fixture_root}/unsafe-worker-plan.stderr"
unsafe_stdout="${fixture_root}/unsafe-worker.stdout"
unsafe_stderr="${fixture_root}/unsafe-worker.stderr"
unsafe_combined="${fixture_root}/unsafe-worker.combined"
mkdir -p -- "${unsafe_capture}"
env -u RHYOLITE_HARNESS -u RHYOLITE_LAUNCHER_HARNESS \
    PATH="${runner_mock_bin}:/usr/bin:/bin" \
    "${RUNNER}" \
    --harness copilot \
    --repo https://github.com/octocat/Hello-World \
    --scope 1 \
    --workspace-root "${unsafe_workspace}" \
    --output-root "${unsafe_output}" \
    --non-interactive \
    --no-open-html \
    --plan-only >"${unsafe_plan}" 2>"${unsafe_plan_stderr}" ||
    fail 'Unsafe worker artifact plan failed.'
[[ ! -s "${unsafe_plan_stderr}" ]] ||
    fail 'Unsafe worker artifact plan wrote stderr.'
unsafe_plan_hash="$(contract_plan_hash "${unsafe_plan}")"
set +e
env -u RHYOLITE_HARNESS -u RHYOLITE_LAUNCHER_HARNESS \
    COPILOT_HOME="${runner_source_home}" \
    RHYOLITE_WORKER_CAPTURE="${unsafe_capture}" \
    RHYOLITE_MOCK_UNSAFE_TEXT=1 \
    TMPDIR="${runner_tmp_root}" \
    PATH="${runner_mock_bin}:/usr/bin:/bin" \
    "${RUNNER}" \
    --harness copilot \
    --repo https://github.com/octocat/Hello-World \
    --scope 1 \
    --workspace-root "${unsafe_workspace}" \
    --output-root "${unsafe_output}" \
    --expected-plan-hash "${unsafe_plan_hash}" \
    --non-interactive \
    --no-open-html >"${unsafe_stdout}" 2>"${unsafe_stderr}"
unsafe_status=$?
set -e
((unsafe_status != 0)) ||
    fail 'Unsafe worker artifact fixture unexpectedly succeeded.'
cat "${unsafe_stdout}" "${unsafe_stderr}" > "${unsafe_combined}"
unsafe_run="$(contract_run_path "${unsafe_stdout}")"
[[ -d "${unsafe_run}" && -f "${unsafe_capture}/started" ]] ||
    fail 'Unsafe worker artifact fixture did not start and preserve a run.'
unsafe_repository="${unsafe_run}/github--octocat--hello-world"
unsafe_state="${unsafe_repository}/state.json"
unsafe_errors="${unsafe_repository}/errors.txt"
unsafe_timeline="${unsafe_repository}/analysis-timeline.txt"
unsafe_transcript="${unsafe_repository}/session.md"
unsafe_request="${unsafe_repository}/request.txt"
contract_assert_worker_contract \
    "${unsafe_run}" \
    "${unsafe_capture}" \
    0 \
    "${fixture_root}/unsafe-worker.normalized"
contract_assert_sanitized_file \
    "${unsafe_combined}" \
    'Unsafe worker terminal sanitization'
contract_assert_sanitized_tree \
    "${unsafe_run}" \
    'Unsafe worker artifact sanitization'
for visible_artifact in \
    "${unsafe_timeline}" \
    "${unsafe_transcript}" \
    "${unsafe_request}"; do
    assert_contains \
        "${visible_artifact}" \
        'ABCDEFGH' \
        'Unsafe worker visible-text preservation'
done
for replacement in \
    'Authorization: [credential omitted]' \
    'https://[credentials omitted]@example.com/path' \
    '[email omitted]'; do
    assert_contains \
        "${unsafe_errors}" \
        "${replacement}" \
        'Unsafe worker error redaction'
done
node - "${unsafe_state}" <<'JS'
const fs = require("fs");
const state = JSON.parse(fs.readFileSync(process.argv[2], "utf8"));
if (state.Status !== "ReviewFailed" ||
    state.ExitCode !== 17 ||
    !state.Session.Id ||
    !state.Session.Name) {
  throw new Error("unsafe worker failure lost status or started-session identity");
}
JS

# Live approved-plan enforcement: a worker whose `task` subagent runs on
# another model is terminated seconds after the event is recorded, not after
# the session completes, and the run fails closed as approved model
# enforcement with the early termination explained.
subagent_workspace="${fixture_root}/subagent-worker-workspace"
subagent_output="${fixture_root}/subagent-worker-output"
subagent_capture="${runner_capture_root}/subagent-worker"
subagent_plan="${fixture_root}/subagent-worker-plan.json"
subagent_stdout="${fixture_root}/subagent-worker.stdout"
subagent_stderr="${fixture_root}/subagent-worker.stderr"
mkdir -p -- "${subagent_capture}"
env -u RHYOLITE_HARNESS -u RHYOLITE_LAUNCHER_HARNESS \
    PATH="${runner_mock_bin}:/usr/bin:/bin" \
    "${RUNNER}" \
    --harness copilot \
    --repo https://github.com/octocat/Hello-World \
    --scope 1 \
    --workspace-root "${subagent_workspace}" \
    --output-root "${subagent_output}" \
    --non-interactive \
    --no-open-html \
    --plan-only >"${subagent_plan}" 2>/dev/null ||
    fail 'Subagent enforcement plan failed.'
subagent_plan_hash="$(contract_plan_hash "${subagent_plan}")"
subagent_started_epoch="$(date +%s)"
set +e
env -u RHYOLITE_HARNESS -u RHYOLITE_LAUNCHER_HARNESS \
    COPILOT_HOME="${runner_source_home}" \
    RHYOLITE_WORKER_CAPTURE="${subagent_capture}" \
    RHYOLITE_MOCK_SUBAGENT_MODEL=gpt-5.5 \
    TMPDIR="${runner_tmp_root}" \
    PATH="${runner_mock_bin}:/usr/bin:/bin" \
    "${RUNNER}" \
    --harness copilot \
    --repo https://github.com/octocat/Hello-World \
    --scope 1 \
    --workspace-root "${subagent_workspace}" \
    --output-root "${subagent_output}" \
    --expected-plan-hash "${subagent_plan_hash}" \
    --non-interactive \
    --no-open-html >"${subagent_stdout}" 2>"${subagent_stderr}"
subagent_status=$?
set -e
subagent_elapsed=$(( $(date +%s) - subagent_started_epoch ))
((subagent_status != 0)) ||
    fail 'Subagent enforcement fixture unexpectedly succeeded.'
if [[ ! -f "${subagent_capture}/subagent-emitted" ||
    ! -f "${subagent_capture}/subagent-terminated" ]]; then
    {
        printf -- '--- subagent enforcement capture ---\n'
        ls -la -- "${subagent_capture}" 2>&1 || true
        printf -- '--- subagent enforcement stdout ---\n'
        cat -- "${subagent_stdout}" 2>&1 || true
        printf -- '--- subagent enforcement stderr ---\n'
        cat -- "${subagent_stderr}" 2>&1 || true
        printf -- '--- subagent enforcement errors.txt ---\n'
        cat -- "$(contract_run_path "${subagent_stdout}")/github--octocat--hello-world/errors.txt" 2>&1 || true
    } >&2
    fail 'Subagent enforcement fixture was not terminated by the runner.'
fi
((subagent_elapsed < 120)) ||
    fail "Subagent enforcement waited ${subagent_elapsed}s instead of stopping the worker promptly."
subagent_run="$(contract_run_path "${subagent_stdout}")"
subagent_repository="${subagent_run}/github--octocat--hello-world"
subagent_errors="${subagent_repository}/errors.txt"
assert_contains "${subagent_stdout}" \
    'Stage: approved model enforcement' \
    'Subagent enforcement terminal stage'
assert_contains "${subagent_stdout}" \
    'approved model enforcement: terminating the review worker after' \
    'Subagent enforcement progress notice'
assert_contains "${subagent_stdout}" \
    'Rhyolite never accepts substituted or downgraded output' \
    'Subagent enforcement remediation'
assert_contains "${subagent_errors}" \
    'Harness failure stage: harness copilot harness_detect_worker_violation' \
    'Subagent enforcement detection stage'
assert_contains "${subagent_errors}" \
    "Copilot started subagent 'security-review' with model 'gpt-5.5' in the review phase" \
    'Subagent enforcement detail'
assert_contains "${subagent_errors}" \
    'Rhyolite terminated the review worker' \
    'Subagent enforcement early-termination record'
[[ ! -e "${subagent_repository}/copilot-output.raw" &&
    ! -e "${subagent_repository}/copilot-output.raw.cursor" ]] ||
    fail 'Subagent enforcement left raw output or its cursor in the artifact directory.'
node - "${subagent_repository}/state.json" <<'JS'
const fs = require("fs");
const state = JSON.parse(fs.readFileSync(process.argv[2], "utf8"));
if (state.Status !== "ReviewFailed" ||
    state.ExitCode === 0 ||
    state.ReportRepair?.Status !== "NotReached" ||
    !state.Session.Id) {
  throw new Error("subagent enforcement did not fail closed before report acceptance");
}
JS

# Same-session worker recovery, end to end through the real runner, the real
# Copilot adapter, and a mock CLI that resumes the session on the same
# --session-id (and, like Copilot CLI 1.0.98-2, rejects --name for it): a
# report cut at the output token limit, a transient
# model-service failure, and a blocked automatic model fallback must all
# complete through paged delivery, and exhausted retries must fail truthfully
# with a deterministic failure analysis.
run_recovery_scenario() {
    local name="$1"
    shift
    local scenario_workspace="${fixture_root}/recovery-${name}-workspace"
    local scenario_output="${fixture_root}/recovery-${name}-output"
    local scenario_plan="${fixture_root}/recovery-${name}-plan.json"
    local scenario_plan_hash

    recovery_capture="${runner_capture_root}/recovery-${name}"
    recovery_stdout="${fixture_root}/recovery-${name}.stdout"
    recovery_stderr="${fixture_root}/recovery-${name}.stderr"
    rm -rf -- "${recovery_capture}"
    mkdir -p -- "${recovery_capture}"
    env -u RHYOLITE_HARNESS -u RHYOLITE_LAUNCHER_HARNESS \
        COPILOT_HOME="${runner_source_home}" \
        TMPDIR="${runner_tmp_root}" \
        RHYOLITE_WORKER_RETRY_DELAY_SECONDS=0 \
        PATH="${runner_mock_bin}:/usr/bin:/bin" \
        "${RUNNER}" \
        --harness copilot \
        --repo https://github.com/octocat/Hello-World \
        --scope 1 \
        --workspace-root "${scenario_workspace}" \
        --output-root "${scenario_output}" \
        --non-interactive \
        --no-open-html \
        --plan-only >"${scenario_plan}" 2>/dev/null ||
        fail "Recovery scenario ${name} plan failed."
    scenario_plan_hash="$(contract_plan_hash "${scenario_plan}")"
    set +e
    env -u RHYOLITE_HARNESS -u RHYOLITE_LAUNCHER_HARNESS \
        COPILOT_HOME="${runner_source_home}" \
        RHYOLITE_WORKER_CAPTURE="${recovery_capture}" \
        RHYOLITE_WORKER_RETRY_DELAY_SECONDS=0 \
        TMPDIR="${runner_tmp_root}" \
        PATH="${runner_mock_bin}:/usr/bin:/bin" \
        "$@" \
        "${RUNNER}" \
        --harness copilot \
        --repo https://github.com/octocat/Hello-World \
        --scope 1 \
        --workspace-root "${scenario_workspace}" \
        --output-root "${scenario_output}" \
        --expected-plan-hash "${scenario_plan_hash}" \
        --non-interactive \
        --no-open-html >"${recovery_stdout}" 2>"${recovery_stderr}"
    recovery_status=$?
    set -e
    recovery_run="$(contract_run_path "${recovery_stdout}")"
    recovery_repository="${recovery_run}/github--octocat--hello-world"
    if [[ ! -f "${recovery_repository}/state.json" ]]; then
        cat -- "${recovery_stdout}" "${recovery_stderr}" >&2 || true
        fail "Recovery scenario ${name} produced no repository state."
    fi
}

assert_recovered_report() {
    local name="$1"

    if ((recovery_status != 0)); then
        {
            printf -- '--- %s stdout ---\n' "${name}"
            cat -- "${recovery_stdout}"
            printf -- '--- %s errors.txt ---\n' "${name}"
            cat -- "${recovery_repository}/errors.txt"
        } >&2 || true
        fail "Recovery scenario ${name} did not complete."
    fi
    # The assembler normalizes only blank lines around the envelope; every
    # content line must match the canonical report exactly and in order.
    cmp -s <(grep -v '^$' "${recovery_repository}/review.txt") \
        <(grep -v '^$' "${runner_mock_bin}/canonical-report.txt") ||
        fail "Recovery scenario ${name} did not reassemble the canonical report."
    [[ ! -e "${recovery_repository}/failure-analysis.md" ]] ||
        fail "Recovery scenario ${name} left a failure analysis for a completed review."
    [[ -z "$(find "${recovery_repository}" -name '*.raw' -o -name '*.cursor' -o -name '.initial-worker-outcome.json')" ]] ||
        fail "Recovery scenario ${name} left raw output, cursors, or staging files."
    [[ "$(stat -c '%a' "${recovery_repository}/worker-recovery")" == 700 ]] ||
        fail "Recovery scenario ${name} worker-recovery directory is not private."
    assert_contains "${recovery_stdout}" 'RHYOLITE PROGRESS | github--octocat--hello-world | worker recovery |' \
        "Recovery scenario ${name} progress"
}

run_recovery_scenario truncated \
    RHYOLITE_MOCK_TRUNCATED_REPORT=1 \
    RHYOLITE_MOCK_PAGE_STYLE=invalid-once
assert_recovered_report truncated
node - "${recovery_repository}/state.json" "${recovery_run}/state.json" <<'JS'
const fs = require("fs");
const state = JSON.parse(fs.readFileSync(process.argv[2], "utf8"));
const run = JSON.parse(fs.readFileSync(process.argv[3], "utf8"));
const recovery = state.WorkerRecovery;
if (state.Status !== "Completed" || recovery?.Status !== "Recovered" ||
    recovery.Trigger !== "truncated" || recovery.ResubmissionRounds !== 2 ||
    recovery.PagesRejected < 1 || recovery.PagesAccepted < 2 ||
    recovery.Continuations < 3 || recovery.TransientRetries !== 0 ||
    state.SecurityCompletion?.DedicatedPass.Request !== "NotNeeded" ||
    state.ReportRepair?.Status !== "NotEligible" ||
    state.Artifacts.FailureAnalysis !== "" ||
    run.WorkerRecoveryPolicy?.DeliveryProtocol !== "RHYOLITE_REPORT_DELIVERY_V1" ||
    run.WorkerRecoveryPolicy?.Available !== true ||
    run.Repositories?.[0]?.WorkerRecovery?.Status !== "Recovered") {
  throw new Error(`truncated report was not recovered through paged delivery: ${JSON.stringify(recovery)}`);
}
JS
assert_contains "${recovery_capture}/continuation-request-1" \
    "Reason: Your previous reply ended before the report's closing delimiter, most likely because it reached the per-response output token limit." \
    'Truncation delivery reason'
assert_contains "${recovery_capture}/continuation-request-1" \
    '- CLAIMS AND REPUTATION INTEGRITY ASSESSMENT: This section was cut off before its end, most likely by the per-response output token limit.' \
    'Truncation delivery diagnostic'
assert_not_contains "${recovery_capture}/continuation-request-1" \
    '- REVIEW CONTEXT' \
    'Truncation delivery re-requested a complete section'
grep -Fq 'is missing required assessment field: Evidence basis:' \
    "${recovery_repository}"/worker-recovery/continuation-*-request.txt ||
    fail 'Resubmission did not tell the worker the exact rejected-page diagnostic.'
assert_contains "${recovery_repository}/handoff.md" 'Worker recovery: Recovered;' \
    'Truncation recovery handoff summary'
# Every continuation resumed the review session with one argv. The mock CLI,
# like Copilot CLI 1.0.98-2, rejects --name when --session-id resolves to an
# existing session, and like Copilot CLI 1.0.118-2 it refuses --agent with
# --model for an existing session, so a continuation that replays the
# approved worker argv verbatim cannot recover.
recovery_session_id="$(
    node -p 'JSON.parse(require("fs").readFileSync(process.argv[1], "utf8")).Session.Id' \
        "${recovery_repository}/state.json"
)"
[[ "$(sort -u "${recovery_capture}/continuations" | wc -l)" -eq 1 ]] ||
    fail 'Recovery continuations used different worker argv.'
[[ " $(head -n 1 "${recovery_capture}/continuations") " == \
    *" --session-id ${recovery_session_id} "* ]] ||
    fail 'Recovery continuations did not resume the review session.'
[[ " $(head -n 1 "${recovery_capture}/continuations") " == \
    *" --agent rhyolite:repo-review-worker "* &&
    " $(head -n 1 "${recovery_capture}/continuations") " != *" --model "* ]] ||
    fail 'Recovery continuations did not keep --agent without --model.'

# A continuation that the CLI resumed without the worker agent, as Copilot
# CLI 1.0.118-2 does for a resume without --agent, ran without the worker's
# instructions: the adapter's session-record check rejects its reply, so the
# recovery stops and the review fails instead of accepting it.
run_recovery_scenario resume-without-agent \
    RHYOLITE_MOCK_TRUNCATED_REPORT=1 \
    RHYOLITE_MOCK_RESUME_WITHOUT_AGENT=1
((recovery_status != 0)) ||
    fail 'A continuation that ran without the worker agent was accepted.'
assert_contains "${recovery_repository}/errors.txt" \
    'Harness failure stage: harness copilot harness_verify_isolation' \
    'Resume without the worker agent failure stage'
assert_contains "${recovery_repository}/errors.txt" \
    "Copilot resumed the worker session without selecting the worker agent 'rhyolite:repo-review-worker' again (recorded: 'none')" \
    'Resume without the worker agent diagnostic'
[[ "$(wc -l < "${recovery_capture}/continuations")" -eq 1 ]] ||
    fail 'Recovery continued a session that had resumed without the worker agent.'

run_recovery_scenario transient \
    RHYOLITE_MOCK_TRANSIENT_FAILURE=1 \
    RHYOLITE_MOCK_CONTINUATION_TRANSIENT=1
assert_recovered_report transient
node - "${recovery_repository}/state.json" <<'JS'
const fs = require("fs");
const state = JSON.parse(fs.readFileSync(process.argv[2], "utf8"));
const recovery = state.WorkerRecovery;
if (recovery?.Status !== "Recovered" || recovery.Trigger !== "interrupted" ||
    state.SecurityCompletion?.Status !== "Complete" ||
    state.SecurityCompletion.DedicatedPass.Request !== "Recovered" ||
    recovery.TransientRetries !== 2 || recovery.TransientRetryLimit !== 2) {
  throw new Error(`transient failure was not recovered in the same session: ${JSON.stringify(recovery)}`);
}
JS
assert_contains "${recovery_repository}/errors.txt" \
    'Worker session error: Execution failed: Failed to get response from the AI model; retried 5 times Last error: unexpected EOF during chunk size line' \
    'Transient session error is recorded'
assert_contains "${recovery_repository}/errors.txt" \
    'Worker outcome: transient model-service failure.' \
    'Transient outcome is recorded'
assert_contains "${recovery_capture}/continuation-request-1" \
    'First finish any remaining analysis that the' \
    'Interrupted session preface'

run_recovery_scenario fallback RHYOLITE_MOCK_FALLBACK_MODEL=claude-opus-4.8
assert_recovered_report fallback
[[ -f "${recovery_capture}/fallback-terminated" ]] ||
    fail 'The live monitor did not stop the automatic model fallback.'
assert_contains "${recovery_repository}/errors.txt" \
    "Copilot attempted an automatic fallback from the approved model 'gpt-5.6-sol' to model 'claude-opus-4.8' in the review phase" \
    'Fallback diagnostic is accurate'
assert_contains "${recovery_repository}/errors.txt" \
    'Worker outcome: automatic model fallback to claude-opus-4.8 was blocked before it produced output.' \
    'Fallback outcome is recorded'
node - "${recovery_repository}/state.json" <<'JS'
const fs = require("fs");
const state = JSON.parse(fs.readFileSync(process.argv[2], "utf8"));
if (state.WorkerRecovery?.Status !== "Recovered" ||
    state.WorkerRecovery.Trigger !== "interrupted" ||
    state.Model !== "gpt-5.6-sol") {
  throw new Error(`blocked fallback was not recovered on the approved model: ${JSON.stringify(state.WorkerRecovery)}`);
}
JS

run_recovery_scenario exhausted \
    RHYOLITE_MOCK_TRANSIENT_FAILURE=1 \
    RHYOLITE_MOCK_CONTINUATION_TRANSIENT=always
((recovery_status != 0)) || fail 'Exhausted recovery unexpectedly succeeded.'
assert_contains "${recovery_stdout}" 'Stage: worker recovery' 'Exhausted recovery stage'
assert_contains "${recovery_stdout}" \
    "Failure analysis ${recovery_repository}/failure-analysis.md" \
    'Exhausted recovery points to the failure analysis'
assert_contains "${recovery_repository}/errors.txt" 'Worker recovery Exhausted:' \
    'Exhausted recovery diagnostic'
node - "${recovery_repository}/state.json" "${recovery_repository}/failure-analysis.json" <<'JS'
const fs = require("fs");
const state = JSON.parse(fs.readFileSync(process.argv[2], "utf8"));
const analysis = JSON.parse(fs.readFileSync(process.argv[3], "utf8"));
if (state.Status !== "ReviewFailed" ||
    state.WorkerRecovery?.Status !== "Exhausted" ||
    state.WorkerRecovery.TransientRetries !== 2 ||
    state.Artifacts.FailureAnalysis !== process.argv[3].replace(/\.json$/, ".md") ||
    analysis.FailureClass !== "model-service" ||
    analysis.Stage !== "worker recovery" ||
    !analysis.SessionErrors[0].startsWith("Execution failed: Failed to get response") ||
    analysis.RecoveryAttempted.WorkerRecovery !== "Exhausted" ||
    !analysis.RecommendedActions.length) {
  throw new Error(`exhausted recovery analysis is wrong: ${JSON.stringify(analysis)}`);
}
JS
assert_contains "${recovery_run}/failure-analysis.md" '- Status: ReviewFailed; stage: worker recovery; class: model-service' \
    'Run-level failure analysis'
[[ "$(stat -c '%a' "${recovery_repository}/failure-analysis.md")" == 600 ]] ||
    fail 'Failure analysis is not private.'

launcher_mock_bin="${fixture_root}/launcher-mock-bin"
launcher_caller="${fixture_root}/launcher-caller"
launcher_default_state="${fixture_root}/launcher-default-state"
launcher_explicit_state="${fixture_root}/launcher-explicit-state"
launcher_default_capture="${fixture_root}/launcher-default.capture"
launcher_explicit_capture="${fixture_root}/launcher-explicit.capture"
# The pre-launch model check bridges authentication from COPILOT_HOME, so the
# launcher cases use an empty fixture home. Its runtime homes belong in the
# launch's private session directory, so a fixture TMPDIR must stay empty.
launcher_copilot_home="${fixture_root}/launcher-copilot-home"
launcher_check_tmp="${fixture_root}/launcher-check-tmp"
mkdir -p -- \
    "${launcher_mock_bin}" \
    "${launcher_caller}" \
    "${launcher_default_state}" \
    "${launcher_explicit_state}" \
    "${launcher_copilot_home}" \
    "${launcher_check_tmp}"
chmod 0700 -- "${launcher_default_state}" "${launcher_explicit_state}" \
    "${launcher_copilot_home}"
cat > "${launcher_mock_bin}/copilot" <<'MOCK_LAUNCHER_COPILOT'
#!/usr/bin/env bash
set -euo pipefail
if [[ "${1-}" == help && "${2-}" == config ]]; then
    cat <<'EOF'
  `model`: AI model to use for Copilot CLI.
    - "gpt-6-sol"
    - "gpt-5.6-sol"
    - "claude-opus-5.5"
    - "claude-fable-5.1"
  `reasoning_effort`: Reasoning effort.
EOF
    exit 0
fi
# Rhyolite's pre-launch model check: answer like non-interactive Copilot, or
# reject the configured model or effort before any model call.
if [[ " $* " == *' --output-format json '* ]]; then
    check_model=''
    check_effort=''
    previous=''
    for argument in "$@"; do
        case "${previous}" in
            --model) check_model="${argument}" ;;
            --reasoning-effort) check_effort="${argument}" ;;
        esac
        previous="${argument}"
    done
    check_prompt="$(cat)"
    if [[ -n "${RHYOLITE_LAUNCHER_CHECK_CAPTURE-}" ]]; then
        {
            printf 'HOME\0%s\0' "${COPILOT_HOME-}"
            printf 'PROMPT\0%s\0' "${check_prompt}"
            printf 'ARGS\0'
            printf '%s\0' "$@"
        } > "${RHYOLITE_LAUNCHER_CHECK_CAPTURE}"
    fi
    printf '%s\n' "${check_model}:${check_effort}" \
        >> "${RHYOLITE_LAUNCHER_CHECK_LOG:-/dev/null}"
    if [[ -n "${MOCK_LAUNCHER_REJECT_MODEL-}" &&
        "${check_model}" == "${MOCK_LAUNCHER_REJECT_MODEL}" ]]; then
        printf 'Error: Model "%s" from --model flag is not available.\n' \
            "${check_model}" >&2
        exit 1
    fi
    case " ${MOCK_LAUNCHER_REJECT_EFFORTS-} " in
        *" ${check_effort} "*)
            printf 'Error: Reasoning effort "%s" is not supported for model "%s".\n' \
                "${check_effort}" "${check_model}" >&2
            exit 1
            ;;
    esac
    if [[ "${MOCK_LAUNCHER_CHECK_ERROR-}" == 1 ]]; then
        printf 'Error: mock model-service failure\n' >&2
        exit 1
    fi
    answer_model="${MOCK_LAUNCHER_ANSWER_MODEL:-${check_model}}"
    printf '{"type":"model.call_start","data":{"turnId":"0","model":"%s"}}\n' \
        "${answer_model}"
    printf '{"type":"assistant.message","data":{"model":"%s","content":"OK","toolRequests":[]}}\n' \
        "${answer_model}"
    printf '{"type":"model.call_final_result","data":{"model":"%s","result":"success"}}\n' \
        "${answer_model}"
    printf '{"type":"session.usage_checkpoint","data":{"promptCacheBreakState":[{"conversation":"main","models":{"%s":{"model":"%s","reasoning_effort":"%s"}}}]}}\n' \
        "${answer_model}" "${answer_model}" "${check_effort}"
    printf '{"type":"result","exitCode":0}\n'
    exit 0
fi
: "${RHYOLITE_LAUNCHER_CAPTURE:?}"
{
    printf 'HARNESS\0%s\0' "${RHYOLITE_LAUNCHER_HARNESS-}"
    printf 'ARGS\0'
    printf '%s\0' "$@"
} > "${RHYOLITE_LAUNCHER_CAPTURE}"
MOCK_LAUNCHER_COPILOT
chmod +x "${launcher_mock_bin}/copilot"

rm -f -- "${launcher_default_capture}"
launcher_help="$(
    env -u RHYOLITE_HARNESS -u RHYOLITE_LAUNCHER_HARNESS \
        RHYOLITE_LAUNCHER_CAPTURE="${launcher_default_capture}" \
        PATH="${launcher_mock_bin}:/usr/bin:/bin" \
        "${LAUNCHER}" --help
)"
[[ "${launcher_help}" == *'--harness ID        Select a registered review harness.'* &&
    "${launcher_help}" == *'Available harnesses:'* &&
    "${launcher_help}" == *'  - copilot'* &&
    "${launcher_help}" == *'  - claude'* &&
    "${launcher_help}" == *'  - codex'* ]] ||
    fail 'Launcher help does not document the registered harness selector.'
[[ "${launcher_help}" != *noop* ]] ||
    fail 'Launcher help exposed the development-only no-op harness.'
[[ ! -e "${launcher_default_capture}" ]] ||
    fail 'Launcher help unexpectedly invoked the downstream Copilot CLI.'
runner_help="$("${RUNNER}" --help)"
[[ "${runner_help}" != *noop* ]] ||
    fail 'Production runner help exposed the development-only no-op harness.'

assert_launcher_pre_activity_failure() {
    local name="$1"
    local marker_mode="$2"
    local marker_value="$3"
    local expected_stage="$4"
    local expected_detail="$5"
    local expected_remediation="$6"
    shift 6
    local capture_path="${fixture_root}/${name}.launcher.capture"
    local state_path="${fixture_root}/${name}.launcher-state"
    local stdout_path="${fixture_root}/${name}.launcher.stdout"
    local stderr_path="${fixture_root}/${name}.launcher.stderr"
    local status
    local -a launcher_environment=(
        env
        -u RHYOLITE_HARNESS
    )

    case "${marker_mode}" in
        unset)
            launcher_environment+=(-u RHYOLITE_LAUNCHER_HARNESS)
            ;;
        set)
            launcher_environment+=(
                "RHYOLITE_LAUNCHER_HARNESS=${marker_value}"
            )
            ;;
        *)
            fail "Invalid launcher marker mode: ${marker_mode}"
            ;;
    esac
    launcher_environment+=(
        NO_COLOR=1
        "XDG_STATE_HOME=${state_path}"
        "RHYOLITE_LAUNCHER_CAPTURE=${capture_path}"
        "PATH=${launcher_mock_bin}:/usr/bin:/bin"
    )

    rm -rf -- "${state_path}"
    rm -f -- "${capture_path}"
    set +e
    (
        cd "${launcher_caller}"
        "${launcher_environment[@]}" "${LAUNCHER}" "$@"
    ) >"${stdout_path}" 2>"${stderr_path}"
    status=$?
    set -e

    ((status == 2)) ||
        fail "${name}: launcher failure returned ${status}, expected 2"
    [[ ! -s "${stdout_path}" ]] ||
        fail "${name}: launcher failure wrote stdout"
    assert_contains "${stderr_path}" "Stage: ${expected_stage}" "${name}"
    assert_contains "${stderr_path}" "${expected_detail}" "${name}"
    assert_contains \
        "${stderr_path}" \
        "${expected_remediation}" \
        "${name} remediation"
    assert_no_terminal_controls "${stderr_path}" "${name}"
    [[ ! -e "${capture_path}" ]] ||
        fail "${name}: launcher invoked Copilot before failing"
    [[ ! -e "${state_path}" ]] ||
        fail "${name}: launcher created state before failing"
}

assert_launcher_pre_activity_failure \
    launcher-noop \
    unset \
    '' \
    'launcher harness validation' \
    "Harness 'noop' is not supported by this Rhyolite installation." \
    'Use --harness copilot with a complete Rhyolite plugin installation.' \
    --harness noop
assert_launcher_pre_activity_failure \
    launcher-equals-codex \
    unset \
    '' \
    'launcher argument validation' \
    'The launcher accepts the harness identifier only as a separate argument.' \
    'Use --harness ID, for example --harness copilot.' \
    --harness=codex
assert_launcher_pre_activity_failure \
    launcher-equals-empty \
    unset \
    '' \
    'launcher argument validation' \
    'The launcher accepts the harness identifier only as a separate argument.' \
    'Use --harness ID, for example --harness copilot.' \
    --harness=
# A mistyped option fails before any state, model check, or harness start
# instead of becoming review request text for the default harness.
assert_launcher_pre_activity_failure \
    launcher-unknown-option \
    unset \
    '' \
    'launcher argument validation' \
    'Unknown option: --harnes' \
    'To start the review request with a hyphen, put the request after --.' \
    --harnes claude --repo https://example.com/owner/repository
assert_launcher_pre_activity_failure \
    launcher-equals-repo \
    unset \
    '' \
    'launcher argument validation' \
    'Unknown option: --repo=https://example.com/owner/repository' \
    'options take their values as separate arguments' \
    --repo=https://example.com/owner/repository
assert_launcher_pre_activity_failure \
    launcher-late-help \
    unset \
    '' \
    'launcher argument validation' \
    '--help was combined with other launcher arguments.' \
    'Run rhyolite --help without any other arguments.' \
    --repo https://example.com/owner/repository --help
assert_launcher_pre_activity_failure \
    launcher-marker-mismatch \
    set \
    bogus \
    'launcher harness context' \
    "Launcher harness 'bogus' does not match selected harness 'copilot'." \
    'unsetting RHYOLITE_LAUNCHER_HARNESS' \
    --harness copilot
assert_launcher_pre_activity_failure \
    launcher-marker-malformed \
    set \
    '../copilot' \
    'launcher harness context' \
    'The launcher harness marker is empty or contains unsupported characters.' \
    'unsetting RHYOLITE_LAUNCHER_HARNESS' \
    --harness copilot

assert_launcher_state_path_failure() {
    local name="$1"
    local state_path="$2"
    local capture_path="${fixture_root}/${name}.launcher.capture"
    local stdout_path="${fixture_root}/${name}.launcher.stdout"
    local stderr_path="${fixture_root}/${name}.launcher.stderr"
    local status

    rm -f -- "${capture_path}"
    set +e
    (
        cd "${launcher_caller}"
        env -u RHYOLITE_HARNESS -u RHYOLITE_LAUNCHER_HARNESS \
            NO_COLOR=1 \
            XDG_STATE_HOME="${state_path}" \
            RHYOLITE_LAUNCHER_CAPTURE="${capture_path}" \
            PATH="${launcher_mock_bin}:/usr/bin:/bin" \
            "${LAUNCHER}" \
                --repo https://example.com/owner/repository.git \
                --model gpt-5.6-sol
    ) >"${stdout_path}" 2>"${stderr_path}"
    status=$?
    set -e

    ((status == 2)) ||
        fail "${name}: unsafe launcher state returned ${status}, expected 2"
    [[ ! -s "${stdout_path}" ]] ||
        fail "${name}: unsafe launcher state wrote stdout"
    assert_contains \
        "${stderr_path}" \
        'Stage: launcher state creation' \
        "${name} stage"
    assert_contains \
        "${stderr_path}" \
        'must be owned by the current user, contain no symlink components, and have no group/world-writable components' \
        "${name} detail"
    [[ ! -e "${capture_path}" ]] ||
        fail "${name}: unsafe launcher state invoked Copilot"
}

launcher_writable_state="${fixture_root}/launcher-writable-state"
mkdir -p -- "${launcher_writable_state}"
chmod 0770 -- "${launcher_writable_state}"
assert_launcher_state_path_failure \
    launcher-writable-state \
    "${launcher_writable_state}"
[[ ! -e "${launcher_writable_state}/rhyolite" ]] ||
    fail 'Writable launcher state was modified before rejection.'

launcher_symlink_state_target="${fixture_root}/launcher-symlink-state-target"
launcher_symlink_state="${fixture_root}/launcher-symlink-state"
mkdir -p -- "${launcher_symlink_state_target}"
chmod 0700 -- "${launcher_symlink_state_target}"
ln -s -- "${launcher_symlink_state_target}" "${launcher_symlink_state}"
assert_launcher_state_path_failure \
    launcher-symlink-state \
    "${launcher_symlink_state}"
[[ ! -e "${launcher_symlink_state_target}/rhyolite" ]] ||
    fail 'Symlinked launcher state target was modified before rejection.'

launcher_default_check_capture="${fixture_root}/launcher-default.check-capture"
# The retired --fleet-mode standard spelling stays accepted with no effect:
# this launch must still match the golden outer-launcher vector exactly.
(
    cd "${launcher_caller}"
    env -u RHYOLITE_HARNESS -u RHYOLITE_LAUNCHER_HARNESS \
        XDG_STATE_HOME="${launcher_default_state}" \
        RHYOLITE_LAUNCHER_CAPTURE="${launcher_default_capture}" \
        RHYOLITE_LAUNCHER_CHECK_CAPTURE="${launcher_default_check_capture}" \
        COPILOT_HOME="${launcher_copilot_home}" \
        TMPDIR="${launcher_check_tmp}" \
        PATH="${launcher_mock_bin}:/usr/bin:/bin" \
        "${LAUNCHER}" \
            --repo https://example.com/owner/repository.git \
            --fleet-mode standard \
            --model gpt-5.6-sol
) 2>"${fixture_root}/launcher-default.stderr"
(
    cd "${launcher_caller}"
    env -u RHYOLITE_LAUNCHER_HARNESS \
        RHYOLITE_HARNESS=bogus \
        XDG_STATE_HOME="${launcher_explicit_state}" \
        RHYOLITE_LAUNCHER_CAPTURE="${launcher_explicit_capture}" \
        COPILOT_HOME="${launcher_copilot_home}" \
        TMPDIR="${launcher_check_tmp}" \
        PATH="${launcher_mock_bin}:/usr/bin:/bin" \
        "${LAUNCHER}" \
            --harness copilot \
            --repo https://example.com/owner/repository.git \
            --model gpt-5.6-sol
) 2>"${fixture_root}/launcher-explicit.stderr"

normalize_launcher_capture() {
    local input_path="$1"
    local output_path="$2"
    local -a fields=()
    local index

    mapfile -d '' -t fields < "${input_path}"
    [[ "${fields[0]-}" == HARNESS &&
        "${fields[1]-}" == copilot &&
        "${fields[2]-}" == ARGS ]] ||
        fail "Launcher capture has invalid harness context: ${input_path}"

    : > "${output_path}"
    index=3
    while ((index < ${#fields[@]})); do
        [[ "${fields[index]}" != *'--harness'* ]] ||
            fail "Launcher forwarded --harness to Copilot: ${input_path}"
        printf '%s\0' "${fields[index]}" >> "${output_path}"
        if [[ "${fields[index]}" == --log-dir ]]; then
            index=$((index + 1))
            ((index < ${#fields[@]})) ||
                fail "Launcher --log-dir is missing its value: ${input_path}"
            printf '%s\0' '<generated-log-dir>' >> "${output_path}"
        fi
        index=$((index + 1))
    done
}

launcher_default_vector="${fixture_root}/launcher-default.vector"
launcher_explicit_vector="${fixture_root}/launcher-explicit.vector"
normalize_launcher_capture \
    "${launcher_default_capture}" \
    "${launcher_default_vector}"
normalize_launcher_capture \
    "${launcher_explicit_capture}" \
    "${launcher_explicit_vector}"
cmp -s "${launcher_default_vector}" "${launcher_explicit_vector}" ||
    fail 'Default and explicit Copilot outer-launcher vectors differ.'

expected_prompt="$(
    cat <<'PROMPT'
RHYOLITE_START_COMMAND_V1
RHYOLITE_LAUNCHER_SETUP_V1
Source=https://example.com/owner/repository.git
Model=gpt-5.6-sol
ReasoningEffort=max
ContextTier=long_context
RememberPreferences=true
END_RHYOLITE_LAUNCHER_SETUP_V1
Begin Rhyolite's guided repository-review setup now.
PROMPT
)"
expected_launcher_args=(
    --experimental
    -C "${launcher_caller}"
    --plugin-dir "${PLUGIN_ROOT}"
    --mode interactive
    --agent rhyolite:repo-review
    --model gpt-5.6-sol
    --reasoning-effort max
    --context long_context
    --log-dir '<generated-log-dir>'
    --no-custom-instructions
    -i "${expected_prompt}"
)
expected_launcher_vector="${fixture_root}/launcher-expected.vector"
printf '%s\0' "${expected_launcher_args[@]}" > "${expected_launcher_vector}"
cmp -s "${expected_launcher_vector}" "${launcher_default_vector}" ||
    fail 'Copilot outer-launcher argv changed from the I1a baseline.'

# A plugin and caller reached through symlinked parent directories must not
# leak their logical paths into the launcher argv: --plugin-dir and -C stay
# physical, so the I1a baseline is unchanged.
launcher_linked_parent="${fixture_root}/launcher-linked-parent"
launcher_linked_state="${fixture_root}/launcher-linked-state"
launcher_linked_capture="${fixture_root}/launcher-linked.capture"
launcher_linked_vector="${fixture_root}/launcher-linked.vector"
mkdir -p -- "${launcher_linked_parent}" "${launcher_linked_state}"
chmod 0700 -- "${launcher_linked_state}"
ln -s -- "${PLUGIN_ROOT}" "${launcher_linked_parent}/plugin"
ln -s -- "${launcher_caller}" "${launcher_linked_parent}/caller"
(
    cd -L -- "${launcher_linked_parent}/caller"
    [[ "$(pwd -L)" == "${launcher_linked_parent}/caller" ]] ||
        fail 'The symlinked launcher caller lost its logical path.'
    env -u RHYOLITE_HARNESS -u RHYOLITE_LAUNCHER_HARNESS \
        XDG_STATE_HOME="${launcher_linked_state}" \
        RHYOLITE_LAUNCHER_CAPTURE="${launcher_linked_capture}" \
        COPILOT_HOME="${launcher_copilot_home}" \
        TMPDIR="${launcher_check_tmp}" \
        PATH="${launcher_mock_bin}:/usr/bin:/bin" \
        "${launcher_linked_parent}/plugin/bin/rhyolite" \
            --repo https://example.com/owner/repository.git \
            --model gpt-5.6-sol
) 2>"${fixture_root}/launcher-linked.stderr"
normalize_launcher_capture \
    "${launcher_linked_capture}" \
    "${launcher_linked_vector}"
cmp -s "${expected_launcher_vector}" "${launcher_linked_vector}" ||
    fail 'Copilot outer-launcher argv kept a logical symlinked path instead of the physical I1a baseline.'

# The pre-launch model check sends one isolated non-interactive Copilot
# request with the selected model, effort, and context and no plugin, agent,
# custom instructions, built-in MCP, write, or shell access from a runtime
# home inside the launch's private session directory, and removes that home
# before the unchanged interactive session starts.
mapfile -d '' -t launcher_check_fields < "${launcher_default_check_capture}"
[[ "${launcher_check_fields[0]-}" == HOME &&
    "${launcher_check_fields[1]-}" == \
        "${launcher_default_state}/rhyolite/launcher/sessions/"*/model-check-1/home &&
    "${launcher_check_fields[2]-}" == PROMPT &&
    "${launcher_check_fields[3]-}" == \
        'Rhyolite model check. Reply with exactly: OK' &&
    "${launcher_check_fields[4]-}" == ARGS ]] ||
    fail 'The pre-launch model check did not use an isolated Copilot home in the launch session directory and the fixed prompt.'
launcher_check_root="${launcher_check_fields[1]%/home}"
expected_check_arguments=(
    -C "${launcher_check_root}/cwd"
    --model gpt-5.6-sol
    --reasoning-effort max
    --context long_context
    --no-ask-user
    --no-color
    --no-custom-instructions
    --disable-builtin-mcps
    --disallow-temp-dir
    --sync-session=off
    --secret-env-vars "${authentication_variables_csv}"
    --available-tools view
    --deny-tool write
    --deny-tool shell
    --stream off
    --output-format json
)
cmp -s <(printf '%s\0' "${launcher_check_fields[@]:5}") \
    <(printf '%s\0' "${expected_check_arguments[@]}") ||
    fail 'The pre-launch model check argv changed from its golden vector.'
[[ -z "$(find "${launcher_check_tmp}" -mindepth 1 -maxdepth 1 -print -quit)" ]] ||
    fail 'The pre-launch model check wrote to TMPDIR.'
[[ ! -e "${launcher_check_root}" &&
    -z "$(find "${launcher_default_state}" -name 'model-check-*' -print -quit)" ]] ||
    fail 'The pre-launch model check left its isolated runtime home.'
assert_contains "${fixture_root}/launcher-default.stderr" \
    'Copilot accepted gpt-5.6-sol at max reasoning effort.' \
    'Pre-launch model check confirmation'

# Without a terminal, a rejected model or effort stops the launcher before
# Copilot starts, and an unverifiable check warns and launches unchanged.
run_launcher_model_check_case() {
    local name="$1"
    shift
    local -a check_environment=()
    local -a launcher_arguments=(
        --repo https://example.com/owner/repository.git
        --model gpt-5.6-sol
    )

    while (($# > 0)) && [[ "$1" != -- ]]; do
        check_environment+=("$1")
        shift
    done
    (($# == 0)) || { shift; launcher_arguments+=("$@"); }
    launcher_check_case_capture="${fixture_root}/${name}.launcher.capture"
    launcher_check_case_stderr="${fixture_root}/${name}.launcher.stderr"
    rm -f -- "${launcher_check_case_capture}"
    mkdir -m 700 -p -- "${fixture_root}/${name}-state"
    set +e
    (
        cd "${launcher_caller}"
        env -u RHYOLITE_HARNESS -u RHYOLITE_LAUNCHER_HARNESS \
            NO_COLOR=1 \
            XDG_STATE_HOME="${fixture_root}/${name}-state" \
            RHYOLITE_LAUNCHER_CAPTURE="${launcher_check_case_capture}" \
            COPILOT_HOME="${launcher_copilot_home}" \
            TMPDIR="${launcher_check_tmp}" \
            PATH="${launcher_mock_bin}:/usr/bin:/bin" \
            "${check_environment[@]}" \
            "${LAUNCHER}" "${launcher_arguments[@]}"
    ) >"${fixture_root}/${name}.launcher.stdout" \
        2>"${launcher_check_case_stderr}"
    launcher_check_case_status=$?
    set -e
    [[ -z "$(find "${launcher_check_tmp}" -mindepth 1 -maxdepth 1 -print -quit)" ]] ||
        fail "${name}: the pre-launch model check wrote to TMPDIR."
    [[ -z "$(find "${fixture_root}/${name}-state" -name 'model-check-*' -print -quit)" ]] ||
        fail "${name}: the pre-launch model check left its isolated runtime home."
}

assert_launcher_model_check_stop() {
    local name="$1"
    local summary="$2"
    local detail="$3"
    local remediation="$4"

    ((launcher_check_case_status == 2)) ||
        fail "${name}: launcher returned ${launcher_check_case_status}, expected 2."
    assert_contains "${launcher_check_case_stderr}" \
        'Stage: launcher model availability' "${name} stage"
    assert_contains "${launcher_check_case_stderr}" \
        "Summary: ${summary}" "${name} summary"
    assert_contains "${launcher_check_case_stderr}" "${detail}" "${name} detail"
    assert_contains "${launcher_check_case_stderr}" \
        "Remediation: ${remediation}" "${name} remediation"
    assert_no_terminal_controls "${launcher_check_case_stderr}" "${name}"
    [[ ! -e "${launcher_check_case_capture}" ]] ||
        fail "${name}: launcher started Copilot after the model check failed."
}

run_launcher_model_check_case launcher-check-model \
    MOCK_LAUNCHER_REJECT_MODEL=gpt-5.6-sol
assert_launcher_model_check_stop launcher-check-model \
    'Copilot reports that model gpt-5.6-sol is not available to your account.' \
    'Error: Model "gpt-5.6-sol" from --model flag is not available.' \
    'Pass --model with a model that your Copilot account can use'
run_launcher_model_check_case launcher-check-effort \
    MOCK_LAUNCHER_REJECT_EFFORTS=max
assert_launcher_model_check_stop launcher-check-effort \
    'Copilot reports that model gpt-5.6-sol does not accept max reasoning effort.' \
    'Error: Reasoning effort "max" is not supported for model "gpt-5.6-sol".' \
    'Pass --reasoning-effort xhigh, the next highest effort'
run_launcher_model_check_case launcher-check-high-effort \
    MOCK_LAUNCHER_REJECT_EFFORTS=high -- --reasoning-effort high
assert_launcher_model_check_stop launcher-check-high-effort \
    'Copilot reports that model gpt-5.6-sol does not accept high reasoning effort.' \
    'Error: Reasoning effort "high" is not supported for model "gpt-5.6-sol".' \
    'Pass --model with another model that accepts high or higher reasoning effort'
for launcher_check_unverified in \
    'launcher-check-error:MOCK_LAUNCHER_CHECK_ERROR=1:Error: mock model-service failure' \
    'launcher-check-substituted:MOCK_LAUNCHER_ANSWER_MODEL=claude-opus-4.8:instead of the approved model'; do
    IFS=: read -r launcher_check_name launcher_check_setting \
        launcher_check_detail <<< "${launcher_check_unverified}"
    run_launcher_model_check_case "${launcher_check_name}" \
        "${launcher_check_setting}"
    ((launcher_check_case_status == 0)) ||
        fail "${launcher_check_name}: an unverifiable model check stopped the launcher."
    assert_contains "${launcher_check_case_stderr}" \
        'Warning: Rhyolite could not verify that Copilot accepts gpt-5.6-sol at max reasoning effort' \
        "${launcher_check_name} warning"
    assert_contains "${launcher_check_case_stderr}" \
        "${launcher_check_detail}" "${launcher_check_name} detail"
    assert_not_contains "${launcher_check_case_stderr}" 'Copilot accepted' \
        "${launcher_check_name} acceptance"
    normalize_launcher_capture \
        "${launcher_check_case_capture}" \
        "${fixture_root}/${launcher_check_name}.vector"
    cmp -s "${expected_launcher_vector}" \
        "${fixture_root}/${launcher_check_name}.vector" ||
        fail "${launcher_check_name}: an unverifiable model check changed the launch."
done

# Stale runtime homes: a sweep removes only the current user's real
# directories with an exact runtime-home name whose lock is free and whose
# whole tree is older than the stale age. A home that a live process holds
# locked, a recently changed home, an unrelated name, and a symlink stay.
sweep_root="${fixture_root}/runtime-home-sweep"
mkdir -m 700 -p -- "${sweep_root}/tmp" "${sweep_root}/target"
for sweep_name in \
    rhyolite-repo-review-copilot.Aa000001 \
    rhyolite-repo-research-claude.Aa000002 \
    rhyolite-report-repair-copilot.Aa000003 \
    rhyolite-report-repair.Aa000004 \
    rhyolite-snapshot-read.Aa000009 \
    rhyolite-repo-review-copilot.Aa000005 \
    rhyolite-repo-review-copilot.Aa000006 \
    rhyolite-repo-review-copilot.too-long-suffix \
    rhyolite-other.Aa000007; do
    mkdir -m 700 -- "${sweep_root}/tmp/${sweep_name}"
    printf 'bridge\n' > "${sweep_root}/tmp/${sweep_name}/config.json"
done
printf 'target\n' > "${sweep_root}/target/config.json"
ln -s -- "${sweep_root}/target" \
    "${sweep_root}/tmp/rhyolite-repo-review-copilot.Aa000008"
find "${sweep_root}" -exec touch -h -d '-2 hours' {} +
touch -- "${sweep_root}/tmp/rhyolite-repo-review-copilot.Aa000006/config.json"
sweep_ready="${sweep_root}/locked"
(
    # shellcheck source=../plugins/rhyolite/lib/harness/common.sh
    source "${HARNESS_COMMON}"
    rhyolite_lock_runtime_home \
        "${sweep_root}/tmp/rhyolite-repo-review-copilot.Aa000005" sweep_lock
    [[ "${sweep_lock}" =~ ^[0-9]+$ ]] || exit 1
    # The lock passes to a child that outlives the owner.
    sleep 30 >/dev/null 2>&1 &
    printf '%s\n' "$!" > "${sweep_ready}"
) || fail 'A runtime home could not be locked.'
[[ -s "${sweep_ready}" ]] || fail 'The runtime-home lock fixture did not start.'
(
    # shellcheck source=../plugins/rhyolite/lib/harness/common.sh
    source "${HARNESS_COMMON}"
    rhyolite_sweep_stale_runtime_homes \
        "${sweep_root}/tmp" "${RHYOLITE_RUNNER_RUNTIME_HOME_PATTERN}"
    printf 'stderr-still-open\n' >&2
) 2> "${sweep_root}/sweep.stderr" || fail 'The runtime-home sweep failed.'
kill "$(cat -- "${sweep_ready}")" 2>/dev/null || true
for sweep_name in \
    rhyolite-repo-review-copilot.Aa000001 \
    rhyolite-repo-research-claude.Aa000002 \
    rhyolite-report-repair-copilot.Aa000003 \
    rhyolite-report-repair.Aa000004 \
    rhyolite-snapshot-read.Aa000009; do
    [[ ! -e "${sweep_root}/tmp/${sweep_name}" ]] ||
        fail "The runtime-home sweep kept the stale home ${sweep_name}."
done
for sweep_name in \
    rhyolite-repo-review-copilot.Aa000005 \
    rhyolite-repo-review-copilot.Aa000006 \
    rhyolite-repo-review-copilot.too-long-suffix \
    rhyolite-other.Aa000007; do
    [[ -f "${sweep_root}/tmp/${sweep_name}/config.json" ]] ||
        fail "The runtime-home sweep removed the protected entry ${sweep_name}."
done
[[ -L "${sweep_root}/tmp/rhyolite-repo-review-copilot.Aa000008" &&
    -f "${sweep_root}/target/config.json" ]] ||
    fail 'The runtime-home sweep followed or removed a symlink.'
[[ "$(cat -- "${sweep_root}/sweep.stderr")" == 'stderr-still-open' ]] ||
    fail 'The runtime-home sweep changed or wrote to standard error.'

# The next launch removes a model-check home that a killed launcher left in
# an earlier session directory and keeps that session's other files.
sweep_launcher_session="${fixture_root}/launcher-check-sweep-state/rhyolite/launcher/sessions/20260101T000000Z-1"
mkdir -m 700 -p -- "${sweep_launcher_session}/model-check-1/home"
chmod 700 -- \
    "${fixture_root}/launcher-check-sweep-state" \
    "${fixture_root}/launcher-check-sweep-state/rhyolite" \
    "${fixture_root}/launcher-check-sweep-state/rhyolite/launcher" \
    "${fixture_root}/launcher-check-sweep-state/rhyolite/launcher/sessions"
printf 'bridge\n' > "${sweep_launcher_session}/model-check-1/home/config.json"
printf 'context\n' > "${sweep_launcher_session}/launch-context.txt"
find "${sweep_launcher_session}" -exec touch -h -d '-2 hours' {} +
# A model-check home reachable only through a symbolic link stays.
sweep_launcher_outside="${fixture_root}/launcher-check-sweep-outside"
mkdir -m 700 -p -- "${sweep_launcher_outside}/model-check-1/home"
printf 'bridge\n' > "${sweep_launcher_outside}/model-check-1/home/config.json"
find "${sweep_launcher_outside}" -exec touch -h -d '-2 hours' {} +
ln -s -- "${sweep_launcher_outside}" \
    "${fixture_root}/launcher-check-sweep-state/rhyolite/launcher/sessions/20260101T000000Z-2"
run_launcher_model_check_case launcher-check-sweep
((launcher_check_case_status == 0)) ||
    fail 'launcher-check-sweep: the launcher did not start.'
[[ -f "${sweep_launcher_session}/launch-context.txt" ]] ||
    fail 'launcher-check-sweep: the sweep removed an earlier session file.'
[[ -f "${sweep_launcher_outside}/model-check-1/home/config.json" ]] ||
    fail 'launcher-check-sweep: the sweep followed a symlinked session directory.'

# Interactively, a rejected effort or model asks for the next highest effort,
# another model, or quit. There is no default answer, the effort never drops
# below high, and end of input quits.
launcher_check_library="${fixture_root}/launcher-model-check.sh"
sed '/^main "\$@"$/d' "${LAUNCHER}" > "${launcher_check_library}"
cat >> "${launcher_check_library}" <<'SH'
source "${1}/lib/harness/common.sh"
rhyolite_harness_load "$1" copilot
LAUNCHER_ACCESS_MODEL="$2"
LAUNCHER_ACCESS_EFFORT="$3"
launcher_check_status=0
ensure_copilot_model_access "$(command -v copilot)" long_context 1 0 "$4" ||
    launcher_check_status=$?
printf '%s %s %s\n' \
    "${launcher_check_status}" "${LAUNCHER_ACCESS_MODEL}" "${LAUNCHER_ACCESS_EFFORT}"
SH
assert_interactive_model_check() {
    local name="$1"
    local answers="$2"
    local expected_result="$3"
    local expected_checks="$4"
    shift 4
    local result
    local check_parent="${fixture_root}/${name}-session"

    rm -f -- "${fixture_root}/${name}.checks"
    mkdir -m 700 -p -- "${check_parent}"
    result="$(
        env COPILOT_HOME="${launcher_copilot_home}" \
            TMPDIR="${launcher_check_tmp}" \
            RHYOLITE_LAUNCHER_CHECK_LOG="${fixture_root}/${name}.checks" \
            PATH="${launcher_mock_bin}:/usr/bin:/bin" \
            "$@" \
            bash "${launcher_check_library}" "${PLUGIN_ROOT}" gpt-5.6-sol max \
                "${check_parent}" \
            <<< "${answers}" 2>"${fixture_root}/${name}.stderr"
    )" || fail "${name}: the interactive model check failed."
    assert_equal "${expected_result}" "${result}" "${name} result"
    assert_equal "${expected_checks}" \
        "$(tr '\n' ' ' < "${fixture_root}/${name}.checks")" "${name} checks"
    [[ -z "$(find "${launcher_check_tmp}" -mindepth 1 -maxdepth 1 -print -quit)" ]] ||
        fail "${name}: the interactive model check wrote to TMPDIR."
    [[ -z "$(find "${check_parent}" -mindepth 1 -maxdepth 1 -print -quit)" ]] ||
        fail "${name}: the interactive model check left its runtime home."
}
assert_interactive_model_check launcher-check-next-effort $'\n1' \
    '0 gpt-5.6-sol xhigh' 'gpt-5.6-sol:max gpt-5.6-sol:xhigh ' \
    MOCK_LAUNCHER_REJECT_EFFORTS=max
assert_contains "${fixture_root}/launcher-check-next-effort.stderr" \
    '  1. Use xhigh, the next highest reasoning effort' \
    'Interactive effort fallback offer'
assert_contains "${fixture_root}/launcher-check-next-effort.stderr" \
    'Enter one of the displayed choice numbers.' \
    'Interactive effort fallback has no default answer'
assert_interactive_model_check launcher-check-high-floor $'1\n1\n2' \
    '3 gpt-5.6-sol high' \
    'gpt-5.6-sol:max gpt-5.6-sol:xhigh gpt-5.6-sol:high ' \
    'MOCK_LAUNCHER_REJECT_EFFORTS=max xhigh high'
assert_not_contains "${fixture_root}/launcher-check-high-floor.stderr" \
    'Use medium' 'Interactive effort fallback stays at or above high'
assert_interactive_model_check launcher-check-other-model $'1\n2' \
    '0 claude-opus-5.5 max' 'gpt-5.6-sol:max claude-opus-5.5:max ' \
    MOCK_LAUNCHER_REJECT_MODEL=gpt-5.6-sol
assert_interactive_model_check launcher-check-end-of-input '' \
    '3 gpt-5.6-sol max' 'gpt-5.6-sol:max ' \
    MOCK_LAUNCHER_REJECT_MODEL=gpt-5.6-sol

run_unlisted_launcher() {
    local name="$1"
    local state_path="$2"
    shift 2

    launcher_unlisted_capture="${fixture_root}/${name}.launcher.capture"
    launcher_unlisted_stderr="${fixture_root}/${name}.launcher.stderr"
    rm -f -- "${launcher_unlisted_capture}"
    set +e
    (
        cd "${launcher_caller}"
        env -u RHYOLITE_HARNESS -u RHYOLITE_LAUNCHER_HARNESS \
            NO_COLOR=1 \
            XDG_STATE_HOME="${state_path}" \
            RHYOLITE_LAUNCHER_CAPTURE="${launcher_unlisted_capture}" \
            COPILOT_HOME="${launcher_copilot_home}" \
            TMPDIR="${launcher_check_tmp}" \
            PATH="${launcher_mock_bin}:/usr/bin:/bin" \
            "${LAUNCHER}" \
                --repo https://example.com/owner/repository.git \
                "$@"
    ) >"${fixture_root}/${name}.launcher.stdout" \
        2>"${launcher_unlisted_stderr}"
    launcher_unlisted_status=$?
    set -e
}

assert_unlisted_launcher_vector() {
    local name="$1"
    local expected_model="$2"
    local expected_allow_line="$3"
    local vector_path="${fixture_root}/${name}.vector"
    local expected_vector_path="${fixture_root}/${name}-expected.vector"
    local prompt

    ((launcher_unlisted_status == 0)) ||
        fail "${name}: launcher returned ${launcher_unlisted_status}, expected 0."
    normalize_launcher_capture \
        "${launcher_unlisted_capture}" \
        "${vector_path}"
    prompt="RHYOLITE_START_COMMAND_V1"$'\n'
    prompt+="RHYOLITE_LAUNCHER_SETUP_V1"$'\n'
    prompt+="Source=https://example.com/owner/repository.git"$'\n'
    prompt+="Model=${expected_model}"$'\n'
    if [[ -n "${expected_allow_line}" ]]; then
        prompt+="${expected_allow_line}"$'\n'
    fi
    prompt+="ReasoningEffort=max"$'\n'
    prompt+="ContextTier=long_context"$'\n'
    prompt+="RememberPreferences=true"$'\n'
    prompt+="END_RHYOLITE_LAUNCHER_SETUP_V1"$'\n'
    prompt+="Begin Rhyolite's guided repository-review setup now."
    printf '%s\0' \
        --experimental \
        -C "${launcher_caller}" \
        --plugin-dir "${PLUGIN_ROOT}" \
        --mode interactive \
        --agent rhyolite:repo-review \
        --model "${expected_model}" \
        --reasoning-effort max \
        --context long_context \
        --log-dir '<generated-log-dir>' \
        --no-custom-instructions \
        -i "${prompt}" > "${expected_vector_path}"
    cmp -s "${expected_vector_path}" "${vector_path}" ||
        fail "${name}: launcher argv or setup block is not the expected opt-in vector."
}

launcher_unlisted_state="${fixture_root}/launcher-unlisted-state"
mkdir -p -- "${launcher_unlisted_state}"
chmod 0700 -- "${launcher_unlisted_state}"
run_unlisted_launcher launcher-unlisted-no-flag \
    "${launcher_unlisted_state}" \
    --model example-unlisted-model
((launcher_unlisted_status == 2)) ||
    fail "Launcher unlisted model without opt-in returned ${launcher_unlisted_status}, expected 2."
assert_contains "${launcher_unlisted_stderr}" \
    'Stage: launcher model validation' \
    'Launcher unlisted model without opt-in'
assert_contains "${launcher_unlisted_stderr}" \
    "The requested model is not in Copilot's offline model catalog." \
    'Launcher unlisted model without opt-in'
assert_contains "${launcher_unlisted_stderr}" \
    'Pass --allow-unlisted-model with this exact model ID' \
    'Launcher unlisted model without opt-in remediation'
[[ ! -e "${launcher_unlisted_capture}" ]] ||
    fail 'Launcher started a Copilot session for an unlisted model without opt-in.'

run_unlisted_launcher launcher-unlisted-flag \
    "${launcher_unlisted_state}" \
    --model example-unlisted-model \
    --allow-unlisted-model
assert_unlisted_launcher_vector \
    launcher-unlisted-flag \
    example-unlisted-model \
    'AllowUnlistedModel=true'
grep -R -F -x -q 'AllowUnlistedModel=true' \
    --include=launch-context.txt "${launcher_unlisted_state}" ||
    fail 'Launcher context did not record the unlisted-model opt-in.'

run_unlisted_launcher launcher-unlisted-auto \
    "${launcher_unlisted_state}" \
    --model auto \
    --allow-unlisted-model
((launcher_unlisted_status == 2)) ||
    fail 'Launcher accepted the Copilot auto selector as an unlisted model.'
assert_contains "${launcher_unlisted_stderr}" \
    'lets Copilot choose a model automatically' \
    'Launcher auto selector'
[[ ! -e "${launcher_unlisted_capture}" ]] ||
    fail 'Launcher started a Copilot session for the auto selector.'

launcher_unlisted_preference_state="${fixture_root}/launcher-unlisted-preference-state"
mkdir -p -- "${launcher_unlisted_preference_state}"
chmod 0700 -- "${launcher_unlisted_preference_state}"
rhyolite_write_preference \
    https://example.com/owner/repository.git \
    copilot \
    example-unlisted-model \
    max \
    long_context \
    "${launcher_unlisted_preference_state}/rhyolite/launcher" ||
    fail 'Could not seed an unlisted-model launcher preference.'
run_unlisted_launcher launcher-unlisted-preference-no-flag \
    "${launcher_unlisted_preference_state}"
assert_contains "${launcher_unlisted_stderr}" \
    'ignored saved settings because model example-unlisted-model is not in the offline Copilot model catalog; pass --allow-unlisted-model to reuse it.' \
    'Launcher saved unlisted preference without opt-in'
assert_unlisted_launcher_vector \
    launcher-unlisted-preference-no-flag \
    gpt-5.6-sol \
    ''
run_unlisted_launcher launcher-unlisted-preference-flag \
    "${launcher_unlisted_preference_state}" \
    --allow-unlisted-model
assert_not_contains "${launcher_unlisted_stderr}" \
    'ignored saved settings' \
    'Launcher saved unlisted preference with opt-in'
assert_unlisted_launcher_vector \
    launcher-unlisted-preference-flag \
    example-unlisted-model \
    'AllowUnlistedModel=true'

# Multi-model security scans on the launcher command line: every selection
# can be explicit or default, --auto-defaults resolves every unspecified
# selection without a prompt, and the setup block carries the result. Each
# scan and consolidation model gets its own pre-launch model check.
run_scan_launcher() {
    local name="$1"
    local state_path="$2"
    shift 2

    launcher_scan_capture="${fixture_root}/${name}.launcher.capture"
    launcher_scan_stderr="${fixture_root}/${name}.launcher.stderr"
    launcher_scan_checks="${fixture_root}/${name}.checks"
    rm -f -- "${launcher_scan_capture}" "${launcher_scan_checks}"
    set +e
    (
        cd "${launcher_caller}"
        env -u RHYOLITE_HARNESS -u RHYOLITE_LAUNCHER_HARNESS \
            NO_COLOR=1 \
            XDG_STATE_HOME="${state_path}" \
            RHYOLITE_LAUNCHER_CAPTURE="${launcher_scan_capture}" \
            RHYOLITE_LAUNCHER_CHECK_LOG="${launcher_scan_checks}" \
            COPILOT_HOME="${launcher_copilot_home}" \
            TMPDIR="${launcher_check_tmp}" \
            PATH="${launcher_mock_bin}:/usr/bin:/bin" \
            "${LAUNCHER}" \
                --repo https://example.com/owner/repository.git \
                "$@"
    ) >"${fixture_root}/${name}.launcher.stdout" \
        2>"${launcher_scan_stderr}"
    launcher_scan_status=$?
    set -e
}

assert_scan_launcher_block() {
    local name="$1"
    local expected_checks="$2"
    shift 2
    local -a fields=()
    local index prompt='' expected

    ((launcher_scan_status == 0)) ||
        fail "${name}: launcher returned ${launcher_scan_status}, expected 0."
    mapfile -d '' -t fields < "${launcher_scan_capture}"
    for ((index = 0; index + 1 < ${#fields[@]}; index++)); do
        [[ "${fields[index]}" == -i ]] && prompt="${fields[index + 1]}"
    done
    expected="RHYOLITE_START_COMMAND_V1"$'\n'
    expected+="RHYOLITE_LAUNCHER_SETUP_V1"$'\n'
    expected+="Source=https://example.com/owner/repository.git"$'\n'
    expected+="Model=gpt-5.6-sol"$'\n'
    expected+="ReasoningEffort=max"$'\n'
    expected+="ContextTier=long_context"$'\n'
    for index in "$@"; do
        expected+="${index}"$'\n'
    done
    expected+="RememberPreferences=true"$'\n'
    expected+="END_RHYOLITE_LAUNCHER_SETUP_V1"$'\n'
    expected+="Begin Rhyolite's guided repository-review setup now."
    assert_equal "${expected}" "${prompt}" "${name} setup block"
    assert_equal "${expected_checks}" \
        "$(tr '\n' ' ' < "${launcher_scan_checks}")" "${name} model checks"
}

assert_scan_launcher_rejected() {
    local name="$1"
    local summary="$2"

    ((launcher_scan_status == 2)) ||
        fail "${name}: launcher returned ${launcher_scan_status}, expected 2."
    assert_contains "${launcher_scan_stderr}" "${summary}" "${name}"
    [[ ! -e "${launcher_scan_capture}" ]] ||
        fail "${name}: the launcher started Copilot after rejecting its scan options."
}

launcher_scan_state="${fixture_root}/launcher-scan-state"
mkdir -p -- "${launcher_scan_state}"
chmod 0700 -- "${launcher_scan_state}"
run_scan_launcher launcher-scan-auto "${launcher_scan_state}" --auto-defaults
assert_scan_launcher_block launcher-scan-auto \
    'gpt-5.6-sol:max claude-opus-5.5:max ' \
    SecurityScans=2 \
    ScanModel=claude-opus-5.5:max \
    ConsolidationModel=gpt-5.6-sol:max \
    AutoDefaults=true
assert_contains "${launcher_scan_stderr}" \
    'Security scans: 2 (scan A gpt-5.6-sol:max; claude-opus-5.5:max); consolidation gpt-5.6-sol:max.' \
    'Launcher auto-default security scans'
grep -R -F -x -q 'SecurityScans=2' \
    --include=launch-context.txt "${launcher_scan_state}" ||
    fail 'Launcher context did not record the security scan count.'

# A default scan model never takes the model requested for a later scan.
run_scan_launcher launcher-scan-explicit "${launcher_scan_state}" \
    --model gpt-5.6-sol --security-scans 3 \
    --scan-model default --scan-model claude-opus-5.5:high \
    --consolidation-model claude-fable-5.1
assert_scan_launcher_block launcher-scan-explicit \
    'gpt-5.6-sol:max claude-fable-5.1:max claude-opus-5.5:high ' \
    SecurityScans=3 \
    ScanModel=claude-fable-5.1:max \
    ScanModel=claude-opus-5.5:high \
    ConsolidationModel=claude-fable-5.1:max
run_scan_launcher launcher-scan-single "${launcher_scan_state}" \
    --security-scans 1 --consolidation-model default
assert_scan_launcher_block launcher-scan-single 'gpt-5.6-sol:max ' \
    SecurityScans=1

run_scan_launcher launcher-scan-count "${launcher_scan_state}" \
    --security-scans 7
assert_scan_launcher_rejected launcher-scan-count \
    'The requested security scan count is invalid.'
# Scans may share a model: the same model and effort gets a warning, and the
# launcher checks each distinct model and effort only once.
run_scan_launcher launcher-scan-duplicate "${launcher_scan_state}" \
    --scan-model gpt-5.6-sol
assert_scan_launcher_block launcher-scan-duplicate 'gpt-5.6-sol:max ' \
    SecurityScans=2 \
    ScanModel=gpt-5.6-sol:max \
    ConsolidationModel=gpt-5.6-sol:max
assert_contains "${launcher_scan_stderr}" \
    'Warning: security scans A and B use the same model and reasoning effort (gpt-5.6-sol at max) and the same context tier; their findings are less independent.' \
    'Launcher duplicate scan warning'
run_scan_launcher launcher-scan-same-model "${launcher_scan_state}" \
    --scan-model gpt-5.6-sol:high
assert_scan_launcher_block launcher-scan-same-model \
    'gpt-5.6-sol:max gpt-5.6-sol:high ' \
    SecurityScans=2 \
    ScanModel=gpt-5.6-sol:high \
    ConsolidationModel=gpt-5.6-sol:max
assert_not_contains "${launcher_scan_stderr}" 'Warning: security scans' \
    'Launcher scans that differ in effort'
# Six scans: default models add another vendor or family first and then
# repeat the least-used suggested model, with one warning per duplicate
# group; an explicit quorum and concurrency reach the setup block.
run_scan_launcher launcher-scan-six "${launcher_scan_state}" \
    --security-scans 6 --scan-concurrency 2 --min-successful-scans 4
assert_scan_launcher_block launcher-scan-six \
    'gpt-5.6-sol:max claude-opus-5.5:max claude-fable-5.1:max ' \
    SecurityScans=6 \
    ScanModel=claude-opus-5.5:max \
    ScanModel=claude-fable-5.1:max \
    ScanModel=claude-opus-5.5:max \
    ScanModel=gpt-5.6-sol:max \
    ScanModel=claude-fable-5.1:max \
    ConsolidationModel=gpt-5.6-sol:max \
    MinimumSuccessfulScans=4 \
    ScanConcurrency=2
for launcher_duplicate_warning in \
    'A and E use the same model and reasoning effort (gpt-5.6-sol at max)' \
    'B and D use the same model and reasoning effort (claude-opus-5.5 at max)' \
    'C and F use the same model and reasoning effort (claude-fable-5.1 at max)'; do
    assert_contains "${launcher_scan_stderr}" \
        "Warning: security scans ${launcher_duplicate_warning}" \
        'Launcher six-scan duplicate warnings'
done
assert_contains "${launcher_scan_stderr}" \
    'Security scans: 6 (scan A gpt-5.6-sol:max; claude-opus-5.5:max, claude-fable-5.1:max, claude-opus-5.5:max, gpt-5.6-sol:max, claude-fable-5.1:max); consolidation gpt-5.6-sol:max; up to 2 run at a time.' \
    'Launcher six-scan summary'
run_scan_launcher launcher-scan-concurrency-single "${launcher_scan_state}" \
    --security-scans 1 --scan-concurrency 4
assert_scan_launcher_block launcher-scan-concurrency-single 'gpt-5.6-sol:max ' \
    SecurityScans=1
run_scan_launcher launcher-scan-concurrency-invalid "${launcher_scan_state}" \
    --scan-concurrency 7
assert_scan_launcher_rejected launcher-scan-concurrency-invalid \
    'The requested security scan concurrency is invalid.'
# Iterations reach the setup block only with multiple scans and above one.
run_scan_launcher launcher-scan-iterations "${launcher_scan_state}" \
    --security-scans 2 --scan-model claude-opus-5.5 --scan-iterations 8
assert_scan_launcher_block launcher-scan-iterations \
    'gpt-5.6-sol:max claude-opus-5.5:max ' \
    SecurityScans=2 \
    ScanModel=claude-opus-5.5:max \
    ConsolidationModel=gpt-5.6-sol:max \
    ScanIterations=8
assert_contains "${launcher_scan_stderr}" \
    'Security scans: 2 (scan A gpt-5.6-sol:max; claude-opus-5.5:max); consolidation gpt-5.6-sol:max; 8 iterations per scan.' \
    'Launcher iterative scan summary'
run_scan_launcher launcher-scan-iterations-one "${launcher_scan_state}" \
    --security-scans 2 --scan-model claude-opus-5.5 --scan-iterations 1
assert_scan_launcher_block launcher-scan-iterations-one \
    'gpt-5.6-sol:max claude-opus-5.5:max ' \
    SecurityScans=2 \
    ScanModel=claude-opus-5.5:max \
    ConsolidationModel=gpt-5.6-sol:max
run_scan_launcher launcher-scan-iterations-invalid "${launcher_scan_state}" \
    --scan-iterations 9
assert_scan_launcher_rejected launcher-scan-iterations-invalid \
    'The requested security scan iteration count is invalid.'
run_scan_launcher launcher-scan-iterations-single "${launcher_scan_state}" \
    --security-scans 1 --scan-iterations 2
assert_scan_launcher_rejected launcher-scan-iterations-single \
    'Iterative security scans require multiple security scans.'
launcher_iteration_reuse_folder="${fixture_root}/launcher iteration reuse/20261026-170519-4448ff3f62cd4db9"
mkdir -p -- "${launcher_iteration_reuse_folder}"
# Iterative scans can reuse an earlier run's scans.
run_scan_launcher launcher-scan-iterations-reuse "${launcher_scan_state}" \
    --security-scans 2 --scan-model claude-opus-5.5 --scan-iterations 2 \
    --reuse-scans "${launcher_iteration_reuse_folder}"
assert_scan_launcher_block launcher-scan-iterations-reuse \
    'gpt-5.6-sol:max claude-opus-5.5:max ' \
    SecurityScans=2 \
    ScanModel=claude-opus-5.5:max \
    ConsolidationModel=gpt-5.6-sol:max \
    ScanIterations=2 \
    "ReuseScans=$(realpath -e -- "${launcher_iteration_reuse_folder}")"
# Cross-lane mode reaches the setup block only with iterations; per-lane is
# the default and adds nothing.
run_scan_launcher launcher-iteration-mode "${launcher_scan_state}" \
    --security-scans 2 --scan-model claude-opus-5.5 --scan-iterations 2 \
    --iteration-mode cross-lane
assert_scan_launcher_block launcher-iteration-mode \
    'gpt-5.6-sol:max claude-opus-5.5:max ' \
    SecurityScans=2 \
    ScanModel=claude-opus-5.5:max \
    ConsolidationModel=gpt-5.6-sol:max \
    ScanIterations=2 \
    IterationMode=cross-lane
assert_contains "${launcher_scan_stderr}" \
    'Security scans: 2 (scan A gpt-5.6-sol:max; claude-opus-5.5:max); consolidation gpt-5.6-sol:max; 2 iterations per scan with one shared briefing per round.' \
    'Launcher cross-lane scan summary'
run_scan_launcher launcher-iteration-mode-per-lane "${launcher_scan_state}" \
    --security-scans 2 --scan-model claude-opus-5.5 --scan-iterations 2 \
    --iteration-mode per-lane
assert_scan_launcher_block launcher-iteration-mode-per-lane \
    'gpt-5.6-sol:max claude-opus-5.5:max ' \
    SecurityScans=2 \
    ScanModel=claude-opus-5.5:max \
    ConsolidationModel=gpt-5.6-sol:max \
    ScanIterations=2
run_scan_launcher launcher-iteration-mode-invalid "${launcher_scan_state}" \
    --iteration-mode sideways
assert_scan_launcher_rejected launcher-iteration-mode-invalid \
    'The requested security scan iteration mode is invalid.'
run_scan_launcher launcher-iteration-mode-single "${launcher_scan_state}" \
    --security-scans 2 --iteration-mode cross-lane
assert_scan_launcher_rejected launcher-iteration-mode-single \
    'Cross-lane iteration mode requires iterative security scans.'
# The cheerleader model is command-line only and needs iterative scans. The
# launcher checks a model that it has not already checked before Copilot
# starts and passes the approved MODEL:EFFORT, or none, in the trusted setup
# block; default leaves the runner's default, the review model.
run_scan_launcher launcher-cheerleader "${launcher_scan_state}" \
    --security-scans 2 --scan-model claude-opus-5.5 --scan-iterations 2 \
    --cheerleader-model claude-fable-5.1:high
assert_scan_launcher_block launcher-cheerleader \
    'gpt-5.6-sol:max claude-opus-5.5:max claude-fable-5.1:high ' \
    SecurityScans=2 \
    ScanModel=claude-opus-5.5:max \
    ConsolidationModel=gpt-5.6-sol:max \
    ScanIterations=2 \
    CheerleaderModel=claude-fable-5.1:high
assert_contains "${launcher_scan_stderr}" \
    'Lane coaching: claude-fable-5.1:high between scan iterations.' \
    'Launcher cheerleader summary'
run_scan_launcher launcher-cheerleader-checked "${launcher_scan_state}" \
    --security-scans 2 --scan-model claude-opus-5.5 --scan-iterations 2 \
    --cheerleader-model claude-opus-5.5
assert_scan_launcher_block launcher-cheerleader-checked \
    'gpt-5.6-sol:max claude-opus-5.5:max ' \
    SecurityScans=2 \
    ScanModel=claude-opus-5.5:max \
    ConsolidationModel=gpt-5.6-sol:max \
    ScanIterations=2 \
    CheerleaderModel=claude-opus-5.5:max
run_scan_launcher launcher-cheerleader-off "${launcher_scan_state}" \
    --security-scans 2 --scan-model claude-opus-5.5 --scan-iterations 2 \
    --cheerleader-model none
assert_scan_launcher_block launcher-cheerleader-off \
    'gpt-5.6-sol:max claude-opus-5.5:max ' \
    SecurityScans=2 \
    ScanModel=claude-opus-5.5:max \
    ConsolidationModel=gpt-5.6-sol:max \
    ScanIterations=2 \
    CheerleaderModel=none
assert_contains "${launcher_scan_stderr}" 'Lane coaching: off.' \
    'Launcher coaching-off summary'
run_scan_launcher launcher-cheerleader-default "${launcher_scan_state}" \
    --security-scans 2 --scan-model claude-opus-5.5 --scan-iterations 2 \
    --cheerleader-model default
assert_scan_launcher_block launcher-cheerleader-default \
    'gpt-5.6-sol:max claude-opus-5.5:max ' \
    SecurityScans=2 \
    ScanModel=claude-opus-5.5:max \
    ConsolidationModel=gpt-5.6-sol:max \
    ScanIterations=2
run_scan_launcher launcher-cheerleader-single "${launcher_scan_state}" \
    --security-scans 2 --cheerleader-model claude-fable-5.1
assert_scan_launcher_rejected launcher-cheerleader-single \
    'A cheerleader model requires iterative security scans.'
run_scan_launcher launcher-cheerleader-invalid "${launcher_scan_state}" \
    --cheerleader-model claude-opus-5.5:low
assert_scan_launcher_rejected launcher-cheerleader-invalid \
    'The requested cheerleader model is invalid.'
run_scan_launcher launcher-cheerleader-unlisted "${launcher_scan_state}" \
    --security-scans 2 --scan-iterations 2 \
    --cheerleader-model example-unlisted-model:high
assert_scan_launcher_rejected launcher-cheerleader-unlisted \
    'The cheerleader model is not available.'
run_scan_launcher launcher-scan-single-consolidation "${launcher_scan_state}" \
    --security-scans 1 --consolidation-model claude-opus-5.5
assert_scan_launcher_rejected launcher-scan-single-consolidation \
    'A consolidation model requires multiple security scans.'
run_scan_launcher launcher-scan-too-many "${launcher_scan_state}" \
    --scan-model claude-opus-5.5 --scan-model claude-fable-5.1 \
    --scan-model gpt-6-sol --scan-model claude-opus-5.5 \
    --scan-model claude-fable-5.1 --scan-model gpt-6-sol
assert_scan_launcher_rejected launcher-scan-too-many \
    'Too many security scan models were requested.'
run_scan_launcher launcher-scan-too-many-for-count "${launcher_scan_state}" \
    --security-scans 2 --scan-model claude-opus-5.5 \
    --scan-model claude-fable-5.1
assert_scan_launcher_rejected launcher-scan-too-many-for-count \
    'Too many security scan models were requested.'
run_scan_launcher launcher-scan-low-effort "${launcher_scan_state}" \
    --scan-model claude-opus-5.5:low
assert_scan_launcher_rejected launcher-scan-low-effort \
    'The requested security scan model is invalid.'
run_scan_launcher launcher-scan-unlisted "${launcher_scan_state}" \
    --scan-model example-unlisted-model
assert_scan_launcher_rejected launcher-scan-unlisted \
    'The model for security scan B is not available.'

# The mechanical model is command-line only. The launcher checks a model it
# has not already checked before Copilot starts and passes the approved
# MODEL:EFFORT in the trusted setup block.
run_scan_launcher launcher-mechanical "${launcher_scan_state}" \
    --security-scans 1 --mechanical-model claude-opus-5.5:high
assert_scan_launcher_block launcher-mechanical \
    'gpt-5.6-sol:max claude-opus-5.5:high ' \
    SecurityScans=1 \
    MechanicalModel=claude-opus-5.5:high
assert_contains "${launcher_scan_stderr}" \
    'Mechanical model: claude-opus-5.5:high (report repair).' \
    'Launcher mechanical model summary'
run_scan_launcher launcher-mechanical-effort "${launcher_scan_state}" \
    --security-scans 1 --mechanical-model gpt-5.6-sol
assert_scan_launcher_block launcher-mechanical-effort 'gpt-5.6-sol:max ' \
    SecurityScans=1 \
    MechanicalModel=gpt-5.6-sol:max
run_scan_launcher launcher-mechanical-default "${launcher_scan_state}" \
    --security-scans 1 --mechanical-model default
assert_scan_launcher_block launcher-mechanical-default 'gpt-5.6-sol:max ' \
    SecurityScans=1
run_scan_launcher launcher-mechanical-low-effort "${launcher_scan_state}" \
    --mechanical-model claude-opus-5.5:low
assert_scan_launcher_rejected launcher-mechanical-low-effort \
    'The requested mechanical model is invalid.'
run_scan_launcher launcher-mechanical-unlisted "${launcher_scan_state}" \
    --mechanical-model example-unlisted-model:high
assert_scan_launcher_rejected launcher-mechanical-unlisted \
    'The mechanical model is not available.'

# The launcher passes an approved quorum, an exact commit, and an earlier run
# output folder whose completed scans the runner may reuse; the commit is
# lowercased and the folder resolved to its canonical absolute path.
launcher_reuse_folder="${fixture_root}/launcher reuse/20261026-170519-4448ff3f62cd4db9"
mkdir -p -- "${launcher_reuse_folder}"
run_scan_launcher launcher-scan-quorum-commit-reuse "${launcher_scan_state}" \
    --security-scans 3 --scan-model claude-opus-5.5 \
    --scan-model claude-fable-5.1 --consolidation-model default \
    --min-successful-scans 2 \
    --commit 7FD1A60B01F91B314F59955A4E4D4E80D8EDF11D \
    --reuse-scans "${launcher_reuse_folder}/"
assert_scan_launcher_block launcher-scan-quorum-commit-reuse \
    'gpt-5.6-sol:max claude-opus-5.5:max claude-fable-5.1:max ' \
    Commit=7fd1a60b01f91b314f59955a4e4d4e80d8edf11d \
    SecurityScans=3 \
    ScanModel=claude-opus-5.5:max \
    ScanModel=claude-fable-5.1:max \
    ConsolidationModel=gpt-5.6-sol:max \
    MinimumSuccessfulScans=2 \
    "ReuseScans=$(realpath -e -- "${launcher_reuse_folder}")"
run_scan_launcher launcher-scan-quorum-invalid "${launcher_scan_state}" \
    --min-successful-scans 7
assert_scan_launcher_rejected launcher-scan-quorum-invalid \
    'The requested minimum successful security scans is invalid.'
run_scan_launcher launcher-scan-quorum-count "${launcher_scan_state}" \
    --security-scans 2 --min-successful-scans 3
assert_scan_launcher_rejected launcher-scan-quorum-count \
    'The minimum successful security scans exceeds the scan count.'
run_scan_launcher launcher-scan-commit-invalid "${launcher_scan_state}" \
    --commit 7fd1a60b
assert_scan_launcher_rejected launcher-scan-commit-invalid \
    'The requested commit is invalid.'
run_scan_launcher launcher-scan-commit-two-repositories "${launcher_scan_state}" \
    --repo https://example.com/owner/other.git \
    --commit 7fd1a60b01f91b314f59955a4e4d4e80d8edf11d
assert_scan_launcher_rejected launcher-scan-commit-two-repositories \
    '--commit and --reuse-scans apply to exactly one repository.'
run_scan_launcher launcher-scan-reuse-missing "${launcher_scan_state}" \
    --reuse-scans "${fixture_root}/no-such-run-folder"
assert_scan_launcher_rejected launcher-scan-reuse-missing \
    'The earlier run output folder was not found or has an unsupported path.'
ln -s -- "${launcher_reuse_folder}" "${fixture_root}/launcher-reuse-link"
run_scan_launcher launcher-scan-reuse-link "${launcher_scan_state}" \
    --reuse-scans "${fixture_root}/launcher-reuse-link"
assert_scan_launcher_rejected launcher-scan-reuse-link \
    'The earlier run output folder was not found or has an unsupported path.'
run_scan_launcher launcher-scan-reuse-single "${launcher_scan_state}" \
    --security-scans 1 --reuse-scans "${launcher_reuse_folder}"
assert_scan_launcher_rejected launcher-scan-reuse-single \
    'Reusing security scans requires multiple security scans.'

# Remembered scan choices come first, and an explicit option still wins.
launcher_scan_remembered_state="${fixture_root}/launcher-scan-remembered-state"
mkdir -p -- "${launcher_scan_remembered_state}"
chmod 0700 -- "${launcher_scan_remembered_state}"
rhyolite_write_security_scan_preference \
    https://example.com/owner/repository.git \
    copilot \
    3 \
    claude-opus-5.5:max \
    "${launcher_scan_remembered_state}/rhyolite/launcher" \
    claude-fable-5.1:high \
    gpt-6-sol:xhigh ||
    fail 'Could not seed a security scan launcher preference.'
run_scan_launcher launcher-scan-remembered \
    "${launcher_scan_remembered_state}" --auto-defaults
assert_scan_launcher_block launcher-scan-remembered \
    'gpt-5.6-sol:max claude-fable-5.1:high gpt-6-sol:xhigh claude-opus-5.5:max ' \
    SecurityScans=3 \
    ScanModel=claude-fable-5.1:high \
    ScanModel=gpt-6-sol:xhigh \
    ConsolidationModel=claude-opus-5.5:max \
    AutoDefaults=true
run_scan_launcher launcher-scan-remembered-override \
    "${launcher_scan_remembered_state}" --auto-defaults --security-scans 2 \
    --consolidation-model default
assert_scan_launcher_block launcher-scan-remembered-override \
    'gpt-5.6-sol:max claude-fable-5.1:high claude-opus-5.5:max ' \
    SecurityScans=2 \
    ScanModel=claude-fable-5.1:high \
    ConsolidationModel=claude-opus-5.5:max \
    AutoDefaults=true

# A remembered model that repeats another scan's model is kept once no model
# that adds diversity is left, and otherwise gives way to such a model.
rhyolite_write_security_scan_preference \
    https://example.com/owner/repository.git \
    copilot \
    4 \
    '' \
    "${launcher_scan_remembered_state}/rhyolite/launcher" \
    claude-opus-5.5:max \
    claude-fable-5.1:max \
    claude-fable-5.1:high ||
    fail 'Could not seed a four-scan launcher preference.'
run_scan_launcher launcher-scan-remembered-repeat \
    "${launcher_scan_remembered_state}" --auto-defaults
assert_scan_launcher_block launcher-scan-remembered-repeat \
    'gpt-5.6-sol:max claude-opus-5.5:max claude-fable-5.1:max claude-fable-5.1:high ' \
    SecurityScans=4 \
    ScanModel=claude-opus-5.5:max \
    ScanModel=claude-fable-5.1:max \
    ScanModel=claude-fable-5.1:high \
    ConsolidationModel=gpt-5.6-sol:max \
    AutoDefaults=true
rhyolite_write_security_scan_preference \
    https://example.com/owner/repository.git \
    copilot \
    3 \
    '' \
    "${launcher_scan_remembered_state}/rhyolite/launcher" \
    claude-opus-5.5:max \
    claude-opus-5.5:high ||
    fail 'Could not seed a repeated-model launcher preference.'
run_scan_launcher launcher-scan-remembered-diverse \
    "${launcher_scan_remembered_state}" --auto-defaults
assert_scan_launcher_block launcher-scan-remembered-diverse \
    'gpt-5.6-sol:max claude-opus-5.5:max claude-fable-5.1:max ' \
    SecurityScans=3 \
    ScanModel=claude-opus-5.5:max \
    ScanModel=claude-fable-5.1:max \
    ConsolidationModel=gpt-5.6-sol:max \
    AutoDefaults=true

# The interactive pickers offer remembered choices first, otherwise suggest
# models from other vendors or families, and accept a model already used.
launcher_prompt_library="${fixture_root}/launcher-scan-prompts.sh"
sed '/^main "\$@"$/d' "${LAUNCHER}" > "${launcher_prompt_library}"
cat >> "${launcher_prompt_library}" <<'SH'
source "${1}/lib/harness/common.sh"
source "${1}/scripts/launcher-preferences.sh"
rhyolite_harness_load "$1" copilot
shift
"$@"
SH
assert_scan_prompt() {
    local name="$1"
    local answers="$2"
    local expected="$3"
    shift 3
    local result

    result="$(
        env PATH="${launcher_mock_bin}:/usr/bin:/bin" \
            bash "${launcher_prompt_library}" "${PLUGIN_ROOT}" "$@" \
            <<< "${answers}" 2>"${fixture_root}/${name}.stderr"
    )" || fail "${name}: the security scan picker failed."
    assert_equal "${expected}" "${result}" "${name} result"
}
assert_scan_prompt launcher-scan-count-fresh '' 2 \
    prompt_for_security_scan_count '' gpt-5.6-sol
assert_contains "${fixture_root}/launcher-scan-count-fresh.stderr" \
    '  1. Two scans (Recommended) - 2' 'Fresh scan count picker'
assert_scan_prompt launcher-scan-count-remembered '' 3 \
    prompt_for_security_scan_count 3 gpt-5.6-sol
assert_contains "${fixture_root}/launcher-scan-count-remembered.stderr" \
    '  1. Keep previously used (3)' 'Remembered scan count picker'
assert_scan_prompt launcher-scan-count-six 5 6 \
    prompt_for_security_scan_count '' gpt-5.6-sol
assert_contains "${fixture_root}/launcher-scan-count-six.stderr" \
    '  5. Six scans - 6' 'Six-scan count picker'
assert_scan_prompt launcher-scan-count-remembered-single 7 1 \
    prompt_for_security_scan_count 3 gpt-5.6-sol
assert_contains "${fixture_root}/launcher-scan-count-remembered-single.stderr" \
    '  7. One integrated security pass - 1' 'Remembered single-pass picker'
assert_scan_prompt launcher-scan-model-fresh '' claude-opus-5.5 \
    prompt_for_scan_model 'Security scan B model' '' 0 1 gpt-5.6-sol
assert_contains "${fixture_root}/launcher-scan-model-fresh.stderr" \
    '  1. claude-opus-5.5 (Recommended) - vendor anthropic' \
    'Fresh scan model picker'
assert_contains "${fixture_root}/launcher-scan-model-fresh.stderr" \
    '  2. claude-fable-5.1 - vendor anthropic' \
    'Fresh scan model picker family suggestion'
assert_contains "${fixture_root}/launcher-scan-model-fresh.stderr" \
    'Models from different vendors or families give the most independent results.' \
    'Fresh scan model picker guidance'
assert_scan_prompt launcher-scan-model-remembered '' claude-fable-5.1:high \
    prompt_for_scan_model 'Security scan B model' claude-fable-5.1:high 0 1 \
    gpt-5.6-sol
assert_contains "${fixture_root}/launcher-scan-model-remembered.stderr" \
    '  1. Keep previously used (claude-fable-5.1:high)' \
    'Remembered scan model picker'
assert_scan_prompt launcher-scan-model-duplicate $'4\ngpt-5.6-sol' \
    gpt-5.6-sol \
    prompt_for_scan_model 'Security scan B model' '' 0 1 gpt-5.6-sol
assert_not_contains "${fixture_root}/launcher-scan-model-duplicate.stderr" \
    'choose a different model' \
    'Scan model picker accepts a model that another scan uses'
assert_scan_prompt launcher-scan-model-catalog $'3\n1:high' gpt-6-sol:high \
    prompt_for_scan_model 'Security scan B model' '' 0 1 gpt-5.6-sol
assert_contains "${fixture_root}/launcher-scan-model-catalog.stderr" \
    '  1. gpt-6-sol' 'Scan model picker numbered catalog'
assert_contains "${fixture_root}/launcher-scan-model-catalog.stderr" \
    'Select model number, or NUMBER:EFFORT [back]: ' \
    'Scan model picker catalog prompt'
# Once every suggested model is in use, the picker offers the least-used
# suggestion, marked as a repeat, and end of input selects it.
assert_scan_prompt launcher-scan-model-repeat '' claude-opus-5.5 \
    prompt_for_scan_model 'Security scan C model' '' 0 1 \
    gpt-6-sol gpt-5.6-sol claude-opus-5.5 claude-fable-5.1
assert_contains "${fixture_root}/launcher-scan-model-repeat.stderr" \
    '  1. claude-opus-5.5 (Recommended) - vendor anthropic, already used by another scan' \
    'Scan model picker repeat suggestion'
[[ "$(
    env PATH="${launcher_mock_bin}:/usr/bin:/bin" \
        bash "${launcher_prompt_library}" "${PLUGIN_ROOT}" \
            prompt_for_scan_model 'Security scan C model' '' 0 1 \
            gpt-6-sol gpt-5.6-sol claude-opus-5.5 claude-fable-5.1 \
        </dev/null 2>/dev/null
)" == claude-opus-5.5 ]] ||
    fail 'The scan model picker did not select the repeat suggestion at end of input.'
assert_scan_prompt launcher-scan-consolidation '' gpt-5.6-sol:max \
    prompt_for_consolidation_model gpt-5.6-sol:max '' 0
assert_contains "${fixture_root}/launcher-scan-consolidation.stderr" \
    '  1. Same as the review model (Recommended) - gpt-5.6-sol:max' \
    'Consolidation model picker'

# shellcheck source=harness-contract-claude.sh
source "${ROOT}/tests/harness-contract-claude.sh"

# shellcheck source=harness-contract-snapshot.sh
source "${ROOT}/tests/harness-contract-snapshot.sh"

# shellcheck source=harness-contract-codex.sh
source "${ROOT}/tests/harness-contract-codex.sh"

printf 'Harness contract validation passed.\n'

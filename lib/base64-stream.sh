#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
set -euo pipefail

readonly T2_MODULE="base64-stream"
readonly T2_STATE_DIR="${HOME}/.t2_state/${T2_MODULE}"
readonly INSTALL_MARKER="${T2_STATE_DIR}/installed"
readonly BIN_LINK="${HOME}/.local/bin/b64s"
readonly CHUNK_SIZE=${CHUNK_SIZE:-65536}

_t2_log()   { echo "[T2:${T2_MODULE}] $*" >&2; }
_t2_error() { _t2_log "X $*"; exit 1; }
_t2_ok()    { _t2_log "ok $*"; }

b64s::install() {
    if [[ -f "${INSTALL_MARKER}" && -L "${BIN_LINK}" && -e "${BIN_LINK}" ]]; then
        _t2_log "deja installe, SKIP"; return 0
    fi
    mkdir -p "$(dirname "${BIN_LINK}")" "${T2_STATE_DIR}"
    local script_path
    script_path="$(realpath "${BASH_SOURCE[0]}")"
    [[ -L "${BIN_LINK}" && ! -e "${BIN_LINK}" ]] && rm -f "${BIN_LINK}"
    ln -sf "${script_path}" "${BIN_LINK}"
    chmod +x "${script_path}"
    touch "${INSTALL_MARKER}"
    _t2_ok "installe -> ${BIN_LINK}"
}

b64s::encode() {
    local input="$1" output="${2:-/dev/stdout}"
    [[ ! -r "${input}" ]] && _t2_error "Impossible de lire: ${input}"
    dd bs="${CHUNK_SIZE}" if="${input}" 2>/dev/null | openssl base64 -A > "${output}"
}

b64s::decode() {
    local input="$1" output="${2:-/dev/stdout}"
    [[ ! -r "${input}" ]] && _t2_error "Impossible de lire: ${input}"
    dd bs="${CHUNK_SIZE}" if="${input}" 2>/dev/null | openssl base64 -d -A > "${output}"
}

b64s::self_test() {
    local test_file="/etc/os-release"
    local tmp_enc="/tmp/.b64s_test.$$" tmp_dec="/tmp/.b64s_restored.$$"
    local result=0
    [[ ! -r "${test_file}" ]] && test_file="/etc/hostname"
    [[ ! -r "${test_file}" ]] && { _t2_log "auto-test SKIP"; return 0; }
    _t2_log "auto-test en cours..."
    if b64s::encode "${test_file}" "${tmp_enc}" && \
       b64s::decode "${tmp_enc}" "${tmp_dec}" && \
       cmp -s "${test_file}" "${tmp_dec}"; then
        _t2_ok "auto-test PASSED"
    else
        _t2_error "auto-test FAILED"
        result=1
    fi
    rm -f "${tmp_enc}" "${tmp_dec}"
    return "${result}"
}

b64s::usage() {
    cat <  [output]
Options: --install, --self-test
HELP
    exit 1
}

if [[ "${BASH_SOURCE[0]}" == "${0}" && -z "${_T2_SOURCE_MODE:-}" ]]; then
    case "${1:-}" in
        --install)   b64s::install; [[ -x "${BIN_LINK}" ]] && "${BIN_LINK}" --self-test ;;
        --self-test) b64s::self_test ;;
        encode)      [[ -z "${2:-}" ]] && b64s::usage; b64s::encode "${2}" "${3:-}" ;;
        decode)      [[ -z "${2:-}" ]] && b64s::usage; b64s::decode "${2}" "${3:-}" ;;
        *)           b64s::usage ;;
    esac
else
    _t2_log "module charge (source)"
fi

#!/usr/bin/env sh
# Build the fixture contracts and exercise them on Stellar testnet.
#
# This script spends testnet resources (one throwaway identity and a few testnet
# transactions). It never touches mainnet, and it never needs a secret key in a
# file: the identity lives in the stellar CLI keystore.
#
# Prerequisites:
#   - stellar-cli 30.0.1 (https://developers.stellar.org/docs/tools/cli)
#   - python3 (used only to encode W... muxed contract addresses, per SEP-23)
#
# Usage:
#   ./scripts/deploy-fixtures.sh            # or: make demo-live
#   FIXTURE_IDENTITY=my-key ./scripts/deploy-fixtures.sh
#
# The script prints contract IDs, transaction hashes when the CLI prints them,
# and the observed result for every call. Paste the real output into
# docs/EVIDENCE.md with the date. Never invent a value.

set -eu

cd "$(dirname "$0")/.."

NETWORK="${FIXTURE_NETWORK:-testnet}"
IDENTITY="${FIXTURE_IDENTITY:-bellcheck-fixture}"
MUX_ID="${FIXTURE_MUX_ID:-1}"
FIXTURES_DIR="fixtures"

command -v stellar >/dev/null 2>&1 || {
    echo "error: stellar CLI not found on PATH (need 30.0.1)" >&2
    exit 1
}
command -v python3 >/dev/null 2>&1 || {
    echo "error: python3 not found (needed to encode W... addresses)" >&2
    exit 1
}

stellar_version=$(stellar --version | awk '{print $2}')
echo "stellar CLI: $stellar_version"
case "$stellar_version" in
    30.*) ;;
    *) echo "warning: stellar-cli 30.0.1 is recommended; found $stellar_version" >&2 ;;
esac

# Encode a W... muxed contract address from a C... contract address and a u64 id.
# SEP-23: version byte 0xb0, payload = 32-byte contract id + 8-byte big-endian id,
# then a 2-byte little-endian CRC16-XModem checksum, base32 upper-case, no padding.
# Upper-case is required: stellar-cli reads a lower-case `w...` string as a key alias.
# Checked against the SEP-23 test vector:
#   CA7QYNF7SOWQ3GLR2BGMZEHXAVIRZA4KVWLTJJFC7MGXUA74P7UJUWDA, id 0
#   -> WA7QYNF7SOWQ3GLR2BGMZEHXAVIRZA4KVWLTJJFC7MGXUA74P7UJUAAAAAAAAAAAAAWWC
w_address() {
    python3 - "$1" "$2" <<'PY'
import base64
import sys

def crc16_xmodem(data):
    crc = 0
    for byte in data:
        crc ^= byte << 8
        for _ in range(8):
            crc = ((crc << 1) ^ 0x1021) & 0xFFFF if crc & 0x8000 else (crc << 1) & 0xFFFF
    return crc

contract = sys.argv[1].strip()
padded = contract.upper() + "=" * ((8 - len(contract) % 8) % 8)
raw = base64.b32decode(padded)
if len(raw) != 35 or raw[0] != 0x10:
    sys.exit("expected a C... contract address")
body = bytes([0xB0]) + raw[1:33] + int(sys.argv[2]).to_bytes(8, "big")
checksum = crc16_xmodem(body).to_bytes(2, "little")
print(base64.b32encode(body + checksum).decode().rstrip("=").upper())
PY
}

# 1. Throwaway testnet identity, funded by friendbot. Never printed, never committed.
if ! stellar keys address "$IDENTITY" >/dev/null 2>&1; then
    echo "== Creating and funding testnet identity '$IDENTITY' =="
    stellar keys generate "$IDENTITY" --network "$NETWORK" --fund
fi
PLAIN_ADDRESS=$(stellar keys address "$IDENTITY")
echo "Plain control address: $PLAIN_ADDRESS"
echo

# 2. Build every fixture with stellar contract build.
echo "== Building fixtures (soroban-sdk 30.0.0, stellar-cli 30.0.1) =="
stellar contract build --manifest-path "$FIXTURES_DIR/Cargo.toml"
echo

wasm_for() {
    find "$FIXTURES_DIR/target" -type f -name "$1.wasm" -path '*release*' | head -n 1
}

deploy() {
    name=$1
    wasm=$(wasm_for "$name")
    if [ -z "$wasm" ]; then
        echo "error: wasm for $name not found under $FIXTURES_DIR/target" >&2
        exit 1
    fi
    stellar contract deploy --wasm "$wasm" --source "$IDENTITY" --network "$NETWORK"
}

# 3. Deploy the four fixtures.
echo "== Deploying fixtures to $NETWORK =="
ID_001_BROKEN=$(deploy bell001_broken)
ID_001_FIXED=$(deploy bell001_fixed)
ID_002_BROKEN=$(deploy bell002_broken)
ID_002_FIXED=$(deploy bell002_fixed)

printf 'bell001_broken contract id: %s\n' "$ID_001_BROKEN"
printf 'bell001_fixed  contract id: %s\n' "$ID_001_FIXED"
printf 'bell002_broken contract id: %s\n' "$ID_002_BROKEN"
printf 'bell002_fixed  contract id: %s\n' "$ID_002_FIXED"
echo

# 3b. CAP-85 external executable reference owner. It stores the bell002_broken
# Wasm hash in an executable reference entry and deploys a child contract that
# uses that entry as its executable.
echo "== Deploying external reference owner and uploading bell002_broken Wasm =="
ID_REF_OWNER=$(deploy external_ref_owner)
REF_WASM_HASH=$(stellar contract upload --wasm "$(wasm_for bell002_broken)" --source "$IDENTITY" --network "$NETWORK")
printf 'external_ref_owner contract id: %s\n' "$ID_REF_OWNER"
printf 'bell002_broken wasm hash: %s\n' "$REF_WASM_HASH"
echo

W_001_BROKEN=$(w_address "$ID_001_BROKEN" "$MUX_ID")
W_001_FIXED=$(w_address "$ID_001_FIXED" "$MUX_ID")
W_002_BROKEN=$(w_address "$ID_002_BROKEN" "$MUX_ID")
W_002_FIXED=$(w_address "$ID_002_FIXED" "$MUX_ID")

printf 'W address for bell001_broken: %s\n' "$W_001_BROKEN"
printf 'W address for bell001_fixed:  %s\n' "$W_001_FIXED"
printf 'W address for bell002_broken: %s\n' "$W_002_BROKEN"
printf 'W address for bell002_fixed:  %s\n' "$W_002_FIXED"
echo

# Invoke a contract and print the observed output, hash (when printed) and status.
# A failing call does not stop the script; the failing result is the evidence.
run_call() {
    id=$1
    shift
    printf '$ stellar contract invoke --network %s --id %s -- %s\n' "$NETWORK" "$id" "$*"
    set +e
    output=$(stellar contract invoke --network "$NETWORK" --source "$IDENTITY" --id "$id" -- "$@" 2>&1)
    status=$?
    set -e
    printf '%s\n' "$output"
    hash=$(printf '%s\n' "$output" | grep -Eo '[0-9a-f]{64}' | head -n 1 || true)
    if [ -n "$hash" ]; then
        printf 'transaction hash: %s\n' "$hash"
        printf 'explorer: https://stellar.expert/explorer/%s/tx/%s\n' "$NETWORK" "$hash"
    fi
    printf 'exit status: %s\n\n' "$status"
}

echo "== EV-001 BELL001 muxed-storage-key =="
echo "-- bell001_broken: record with a W address (expected: trap in the host) --"
run_call "$ID_001_BROKEN" record --to "$W_001_BROKEN" --amount 100
echo "-- bell001_fixed: record with a W address (expected: success) --"
run_call "$ID_001_FIXED" record --to "$W_001_FIXED" --amount 100
echo "-- bell001_fixed: amount with the same W address (expected: 100) --"
run_call "$ID_001_FIXED" amount --to "$W_001_FIXED"

echo "== EV-002 BELL002 plain-address-destination =="
echo "-- bell002_broken: deposit with a W address (expected: rejected) --"
run_call "$ID_002_BROKEN" deposit --to "$W_002_BROKEN" --amount 100
echo "-- bell002_broken: control deposit with a plain G address (expected: success) --"
run_call "$ID_002_BROKEN" deposit --to "$PLAIN_ADDRESS" --amount 100
echo "-- bell002_fixed: deposit with a W address (expected: success) --"
run_call "$ID_002_FIXED" deposit --to "$W_002_FIXED" --amount 100
echo "-- bell002_fixed: amount with the same W address (expected: 100) --"
run_call "$ID_002_FIXED" amount --to "$W_002_FIXED"

echo "== EV-003 CAP-85 external executable reference =="
echo "-- external_ref_owner: publish bell002_broken Wasm under tag bell002_broken --"
run_call "$ID_REF_OWNER" publish --tag bell002_broken --wasm_hash "$REF_WASM_HASH"
echo "-- external_ref_owner: deploy a child contract that uses the external reference --"
set +e
child_output=$(stellar contract invoke --network "$NETWORK" --source "$IDENTITY" --id "$ID_REF_OWNER" -- deploy --tag bell002_broken 2>&1)
child_status=$?
set -e
printf '%s\n' "$child_output"
child_hash=$(printf '%s\n' "$child_output" | grep -Eo '[0-9a-f]{64}' | head -n 1 || true)
if [ -n "$child_hash" ]; then
    printf 'transaction hash: %s\n' "$child_hash"
    printf 'explorer: https://stellar.expert/explorer/%s/tx/%s\n' "$NETWORK" "$child_hash"
fi
printf 'exit status: %s\n' "$child_status"
ID_REF_CHILD=$(printf '%s\n' "$child_output" | grep -Eo 'C[A-Z2-7]{55}' | head -n 1 || true)
if [ -z "$ID_REF_CHILD" ]; then
    echo "error: child contract id not found in deploy output" >&2
    exit 1
fi
printf 'external_ref_child contract id: %s\n\n' "$ID_REF_CHILD"

echo "-- external_ref_child: control deposit with a plain G address (expected: success) --"
run_call "$ID_REF_CHILD" deposit --to "$PLAIN_ADDRESS" --amount 100

echo "-- bellcheck chain on external_ref_child (expected: BELL002C through ExternalRef) --"
run_bellcheck_chain() {
    if [ -n "${BELLCHECK:-}" ]; then
        "$BELLCHECK" "$@"
    elif command -v bellcheck >/dev/null 2>&1; then
        bellcheck "$@"
    elif [ -f Cargo.toml ] && grep -q 'bellcheck-cli' Cargo.toml; then
        cargo run --quiet -p bellcheck-cli -- "$@"
    else
        echo "bellcheck is not installed; run: bellcheck $*"
        return 127
    fi
}
set +e
run_bellcheck_chain chain "$ID_REF_CHILD" --source "$FIXTURES_DIR" --fail-on warn
check_status=$?
set -e
printf 'exit status: %s\n\n' "$check_status"

echo "Copy the contract IDs, W addresses, hashes and observed results into docs/EVIDENCE.md, with the date."

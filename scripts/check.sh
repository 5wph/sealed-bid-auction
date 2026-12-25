#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

if ! command -v solc >/dev/null 2>&1; then
  echo 'solc is required' >&2
  exit 1
fi

solc --bin --abi -o "$TMP" "$ROOT/SealedBidAuction.sol" >/dev/null
test -s "$TMP/SealedBidAuction.bin"
test -s "$TMP/SealedBidAuction.abi"
echo 'contract compiled and ABI/bytecode are present'

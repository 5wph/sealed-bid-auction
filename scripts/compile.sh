#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONTRACT="$ROOT/SealedBidAuction.sol"
OUT="${1:-$ROOT/build}"

if ! command -v solc >/dev/null 2>&1; then
  echo 'solc is required' >&2
  exit 1
fi

mkdir -p "$OUT"
solc --bin --abi --optimize --overwrite -o "$OUT" "$CONTRACT"
echo "wrote ABI and bytecode to $OUT"

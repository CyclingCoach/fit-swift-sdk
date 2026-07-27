#!/usr/bin/env bash
# fix-misaligned-load.sh
#
# Replaces .load(as:) and .load(fromByteOffset:, as:) with their
# .loadUnaligned() equivalents in Sources/**/*.swift to prevent
# memory-alignment crashes on Linux.
#
# Idempotent — safe to run multiple times.

set -euo pipefail

SOURCES_DIR="${1:-Sources}"
CHANGED=0

if [[ ! -d "$SOURCES_DIR" ]]; then
  echo "Error: directory '$SOURCES_DIR' not found" >&2
  exit 1
fi

while IFS= read -r -d '' file; do
  original=$(cat "$file")

  # Replace .load(as: with .loadUnaligned(as:
  modified=$(sed 's/\.load(as:/\.loadUnaligned(as:/g' <<< "$original")

  # Replace .load(fromByteOffset: with .loadUnaligned(fromByteOffset:
  modified=$(sed 's/\.load(fromByteOffset:/\.loadUnaligned(fromByteOffset:/g' <<< "$modified")

  # Revert single-byte types — 1-byte loads can't be misaligned
  modified=$(sed 's/\.loadUnaligned(as: UInt8\.self)/.load(as: UInt8.self)/g' <<< "$modified")
  modified=$(sed 's/\.loadUnaligned(as: Int8\.self)/.load(as: Int8.self)/g' <<< "$modified")
  modified=$(sed 's/\.loadUnaligned(fromByteOffset: \([^,]*\), as: UInt8\.self)/.load(fromByteOffset: \1, as: UInt8.self)/g' <<< "$modified")
  modified=$(sed 's/\.loadUnaligned(fromByteOffset: \([^,]*\), as: Int8\.self)/.load(fromByteOffset: \1, as: Int8.self)/g' <<< "$modified")

  if [[ "$original" != "$modified" ]]; then
    echo "$modified" > "$file"
    echo "Patched: $file"
    CHANGED=$((CHANGED + 1))
  fi
done < <(find "$SOURCES_DIR" -name '*.swift' -print0)

echo "Done. $CHANGED file(s) patched."

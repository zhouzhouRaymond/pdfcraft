#!/usr/bin/env bash
# Reject a Linux payload that requires a glibc symbol newer than the release ceiling.
#
# Usage: packaging/linux/check-glibc.sh CEILING ELF...
# Example: packaging/linux/check-glibc.sh 2.31 target/release/pdfcraft
set -euo pipefail

if [[ $# -lt 2 ]]; then
  echo "usage: $0 CEILING ELF..." >&2
  exit 2
fi

ceiling="$1"
shift
if [[ ! "$ceiling" =~ ^[0-9]+(\.[0-9]+)+$ ]]; then
  echo "error: invalid glibc version ceiling: $ceiling" >&2
  exit 2
fi

if ! command -v readelf >/dev/null 2>&1; then
  echo "error: binutils (readelf) is required" >&2
  exit 2
fi

failed=0
for file in "$@"; do
  if [[ ! -f "$file" ]] || ! readelf --file-header "$file" >/dev/null 2>&1; then
    echo "error: not an ELF file: $file" >&2
    failed=1
    continue
  fi

  versions="$(
    readelf --version-info "$file" 2>/dev/null \
      | grep -oE 'GLIBC_[0-9]+(\.[0-9]+)+' \
      | cut -d_ -f2 \
      | sort -Vu \
      || true
  )"
  if [[ -z "$versions" ]]; then
    echo "glibc check: $file has no glibc symbol requirements"
    continue
  fi

  maximum="$(tail -n 1 <<<"$versions")"
  if [[ "$(printf '%s\n%s\n' "$ceiling" "$maximum" | sort -V | tail -n 1)" != "$ceiling" ]]; then
    echo "error: $file requires GLIBC_$maximum, above the $ceiling ceiling" >&2
    failed=1
  else
    echo "glibc check: $file requires at most GLIBC_$maximum (ceiling $ceiling)"
  fi
done

exit "$failed"

#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

for tool in yq jq nix-prefetch-git nix; do
  command -v "$tool" >/dev/null 2>&1 || {
    printf 'update-deps: %s is required; run this script inside nix develop\n' "$tool" >&2
    exit 1
  }
done

root_json="$(mktemp "${TMPDIR:-/tmp}/boorusama-pubspec-lock.XXXXXX")"
cli_json="$(mktemp "${TMPDIR:-/tmp}/boorusama-cli-pubspec-lock.XXXXXX")"
i18n_cli_json="$(mktemp "${TMPDIR:-/tmp}/boorusama-i18n-cli-pubspec-lock.XXXXXX")"
hash_lines="$(mktemp "${TMPDIR:-/tmp}/boorusama-git-hashes.XXXXXX")"
hash_json="$(mktemp "${TMPDIR:-/tmp}/boorusama-git-hashes-json.XXXXXX")"
trap 'rm -f "$root_json" "$cli_json" "$i18n_cli_json" "$hash_lines" "$hash_json"' EXIT

yq . "$ROOT/pubspec.lock" >"$root_json"
yq . "$ROOT/dev/boorusama_cli/pubspec.lock" >"$cli_json"
yq . "$ROOT/dev/i18n_cli/pubspec.lock" >"$i18n_cli_json"

while IFS=$'\t' read -r name url revision; do
  printf 'Prefetching %s\n' "$name" >&2
  result="$(nix-prefetch-git --quiet --url "$url" --rev "$revision")"
  hash="$(jq -r '.hash // .sha256' <<<"$result")"
  if [[ "$hash" != sha256-* ]]; then
    hash="$(nix hash convert --hash-algo sha256 --to sri "$hash")"
  fi
  printf '%s\t%s\n' "$name" "$hash" >>"$hash_lines"
done < <(
  jq -r '
    .packages
    | to_entries[]
    | select(.value.source == "git")
    | [.key, .value.description.url, .value.description["resolved-ref"]]
    | @tsv
  ' "$root_json"
)

jq -Rn '
  [inputs | split("\t") | {(.[0]): .[1]}]
  | add // {}
' <"$hash_lines" >"$hash_json"

chmod 0644 "$root_json" "$cli_json" "$i18n_cli_json" "$hash_json"
mv "$root_json" "$ROOT/nix/pubspec.lock.json"
mv "$cli_json" "$ROOT/nix/cli-pubspec.lock.json"
mv "$i18n_cli_json" "$ROOT/nix/i18n-cli-pubspec.lock.json"
mv "$hash_json" "$ROOT/nix/git-hashes.json"

printf 'Updated Nix dependency metadata.\n'

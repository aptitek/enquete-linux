#!/usr/bin/env bash
set -euo pipefail

declare -A EXPECTED_HASHES=(
  [1]="c0de2a581f1842fb381481f6431bcc34fcf790e611e21b8e00f9f0b580d0f0ed"
  [2]="fe76f20e1180bdcc9f43747b9f3a985542138d522e754339fa85ecded41c7125"
  [3]="7d842794211e7b2f117b924634b77b83b2184e232c26bda48f6bae5a6c2d5fba"
  [4]="324d25963617a2dd7d2452583dcaf690f23c1f0d6ac3606beb473ea9c60c7a68"
  [5]="d7f97c5d36c6d90e21892a0f764ad433d8a414a4925ac8fb7f24241897803e27"
  [6]="965b6ee48a87c74d90783bef5c26040412457455290678fcd580f450fbf69f9c"
  [7]="11c1520bce2e8bb416266cb7817b3fb34c9c0b7f6a9eb10aa7c0b8d60b768a2b"
)

if [ "$#" -ne 2 ]; then
  printf 'Usage : %s <numero_etape 1..7> <flag>\n' "$0" >&2
  exit 2
fi

step="$1"
candidate="$2"
expected="${EXPECTED_HASHES[$step]:-}"

if [ -z "$expected" ]; then
  printf 'Etape inconnue : %s (attendu : 1 a 7)\n' "$step" >&2
  exit 2
fi

actual="$(printf '%s' "$candidate" | sha256sum | cut -d' ' -f1)"
if [ "$actual" = "$expected" ]; then
  printf '\033[1;32m[OK]\033[0m Flag %s valide !\n' "$step"
  exit 0
fi

printf '\033[1;31m[ECHEC]\033[0m Flag %s incorrect. Verifie le decodage et les espaces.\n' "$step" >&2
exit 1

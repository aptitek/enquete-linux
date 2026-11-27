#!/usr/bin/env bash
set -euo pipefail

encode_rev() {
  local input="$1"
  printf '%s' "$input" | rev
}

encode_b64() {
  local input="$1"
  printf '%s' "$input" | base64 -w 0
}

encode_b32() {
  local input="$1"
  printf '%s' "$input" | base32 -w 0
}

encode_rot13() {
  local input="$1"
  printf '%s' "$input" | tr 'A-Za-z' 'N-ZA-Mn-za-m'
}

hash_sha256() {
  local input="$1"
  printf '%s' "$input" | sha256sum | cut -d' ' -f1
}

encode_xor_hex() {
  local plaintext="$1"
  local key="$2"
  local out=""
  local i=0
  local key_len="${#key}"
  local text_len="${#plaintext}"
  while [ "$i" -lt "$text_len" ]; do
    local p_char="${plaintext:$i:1}"
    local k_idx=$((i % key_len))
    local k_char="${key:$k_idx:1}"
    local p_ord
    local k_ord
    p_ord="$(printf '%d' "'$p_char")"
    k_ord="$(printf '%d' "'$k_char")"
    local xored=$((p_ord ^ k_ord))
    out="${out}$(printf '%02x' "$xored")"
    i=$((i + 1))
  done
  printf '%s' "$out"
}

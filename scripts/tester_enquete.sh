#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
ARCHIVE="${REPO_ROOT}/dossier_scelle.tar.gz"
VERIFIER="${REPO_ROOT}/verifier_flags.sh"
TEST_DIR=""

cleanup() {
  if [ -n "$TEST_DIR" ] && [ -d "$TEST_DIR" ]; then
    chmod -R u+rwx "$TEST_DIR" 2>/dev/null || true
    rm -rf "$TEST_DIR"
  fi
}

assert_eq() {
  local label="$1"
  local expected="$2"
  local actual="$3"
  if [ "$expected" != "$actual" ]; then
    printf '[FAIL] %s : attendu=%s, obtenu=%s\n' "$label" "$expected" "$actual" >&2
    exit 1
  fi
}

verify_etape_1() {
  local base="$1"
  local badge="${base}/01_vestibule/.cache_badge/.badge_07.txt"
  local flag_1
  flag_1="$(grep -E '^}' "$badge" | rev)"
  assert_eq "Etape 1 format" "APTI{" "${flag_1:0:5}"
  "$VERIFIER" 1 "$flag_1"
}

verify_etape_2() {
  local base="$1"
  local work="${base}/02_archives_maquillees"
  local mime_1
  mime_1="$(file -b "${work}/photo_vacances.jpg")"
  case "$mime_1" in
    bzip2*) ;;
    *) printf '[FAIL] Etape 2 : attendu bzip2, obtenu %s\n' "$mime_1" >&2; exit 1 ;;
  esac

  bzcat "${work}/photo_vacances.jpg" > "${work}/layer1.xz"
  xzcat "${work}/layer1.xz" > "${work}/layer2.tar"
  tar -xf "${work}/layer2.tar" -C "$work"
  local b64_line
  b64_line="$(zcat "${work}/preuve_finale.bin" | grep -E '^[A-Za-z0-9+/=]{20,}$')"
  local flag_2
  flag_2="$(printf '%s' "$b64_line" | base64 -d)"
  assert_eq "Etape 2 format" "APTI{" "${flag_2:0:5}"
  "$VERIFIER" 2 "$flag_2"
}

verify_etape_3() {
  local base="$1"
  local sas="${base}/03_chambre_forte/sas_securise"
  if (cd "$sas" 2>/dev/null); then
    printf '[FAIL] Etape 3 : sas_securise ne devrait pas etre traversable avant chmod\n' >&2
    exit 1
  fi
  chmod u+rx "$sas"
  chmod u+r "${sas}/dossier_scelle.txt"
  local rot_line
  rot_line="$(grep -E '^NCGV\{' "${sas}/dossier_scelle.txt")"
  local flag_3
  flag_3="$(printf '%s' "$rot_line" | tr 'A-Za-z' 'N-ZA-Mn-za-m')"
  assert_eq "Etape 3 format" "APTI{" "${flag_3:0:5}"
  "$VERIFIER" 3 "$flag_3"
}

verify_etape_4() {
  local base="$1"
  local dir="${base}/04_inodes_et_liens"
  local twin
  twin="$(find "${dir}/salle_archives" -type f -links 2)"
  assert_eq "Etape 4 jumeau" "${dir}/salle_archives/archive_17.txt" "$twin"

  local target_next
  target_next="$(readlink "${dir}/direction_suivante")"
  assert_eq "Etape 4 symlink" "../05_sabotage_config" "$target_next"

  local b32_line
  b32_line="$(grep -E '^[A-Z2-7=]{20,}$' "$twin")"
  local flag_4
  flag_4="$(printf '%s' "$b32_line" | base32 -d)"
  "$VERIFIER" 4 "$flag_4"
}

verify_etape_5() {
  local base="$1"
  local dir="${base}/05_sabotage_config"
  local diff_line
  diff_line="$(diff -u "${dir}/nginx_reference.conf" "${dir}/nginx_compromis.conf" \
    | grep -E '^\+.*SABOTAGE_TRACE' || true)"
  local token
  token="$(printf '%s' "$diff_line" | awk '{print $NF}')"
  local flag_5
  flag_5="$(printf '%s' "$token" | rev | base64 -d)"
  assert_eq "Etape 5 format" "APTI{" "${flag_5:0:5}"
  "$VERIFIER" 5 "$flag_5"
}

verify_etape_6_and_7() {
  local base="$1"
  local dir6="${base}/06_flux_et_journaux"
  local cle_line
  cle_line="$("${dir6}/capteur_flux.sh" 2>/dev/null | base64 -d)"
  local cle_val="${cle_line#CLE_ENQUETE=}"

  local top_ip
  top_ip="$(grep -E 'Failed password' "${dir6}/auth_ssh.log" \
    | grep -oE 'from [0-9]+\.[0-9]+\.[0-9]+\.[0-9]+' \
    | cut -d' ' -f2 | sort | uniq -c | sort -rn | head -n 1 | awk '{print $2}')"

  local trace_b64
  trace_b64="$(grep -E "Accepted password.*${top_ip}" "${dir6}/auth_ssh.log" \
    | sed -E 's/.*trace_b64=([^ ]+).*/\1/')"
  local flag_6
  flag_6="$(printf '%s' "$trace_b64" | base64 -d)"
  "$VERIFIER" 6 "$flag_6"

  local coffre="${base}/07_coffre_final/coffre.sh"
  if [ -x "$coffre" ]; then
    printf '[FAIL] Etape 7 : coffre.sh ne devrait pas etre executable au depart\n' >&2
    exit 1
  fi
  chmod u+x "$coffre"

  local rc=0
  (unset CLE_ENQUETE; "$coffre" "$top_ip" >/dev/null 2>&1) || rc=$?
  assert_eq "Etape 7 code retour sans env" "10" "$rc"

  rc=0
  (export CLE_ENQUETE="$cle_val"; "$coffre" >/dev/null 2>&1) || rc=$?
  assert_eq "Etape 7 code retour sans arg" "20" "$rc"

  rc=0
  (export CLE_ENQUETE="$cle_val"; "$coffre" "1.2.3.4" >/dev/null 2>&1) || rc=$?
  assert_eq "Etape 7 code retour mauvaise IP" "30" "$rc"

  local out
  out="$(CLE_ENQUETE="$cle_val" "$coffre" "$top_ip")"
  local flag_7
  flag_7="$(printf '%s' "$out" | grep -oE 'APTI\{[^}]+\}')"
  "$VERIFIER" 7 "$flag_7"
}

main() {
  TEST_DIR="$(mktemp -d)"
  trap cleanup EXIT

  tar -xzf "$ARCHIVE" -C "$TEST_DIR"
  local base="${TEST_DIR}/enquete_eclipse"

  verify_etape_1 "$base"
  verify_etape_2 "$base"
  verify_etape_3 "$base"
  verify_etape_4 "$base"
  verify_etape_5 "$base"
  verify_etape_6_and_7 "$base"

  printf 'Toutes les 7 etapes et assertions ont reussi !\n'
}

main "$@"

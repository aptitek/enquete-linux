#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

source "${SCRIPT_DIR}/lib_crypto.sh"
source "${SCRIPT_DIR}/lib_etapes_1_4.sh"
source "${SCRIPT_DIR}/lib_etapes_5_7.sh"

FLAG_1="APTI{l_ombre_se_cache_dans_les_points}"
FLAG_2="APTI{les_extensions_mentent_file_dit_vrai}"
FLAG_3="APTI{chmod_ouvre_les_portes_posix}"
FLAG_4="APTI{un_inode_deux_noms_meme_destin}"
FLAG_5="APTI{diff_revele_le_moindre_sabotage}"
FLAG_6="APTI{les_logs_ne_mentent_jamais}"
FLAG_7="APTI{enquete_resolue_maitre_du_shell}"

CLE_ENQUETE="ECLIPSE-42-POSIX"
IP_ATTAQUANT="198.51.100.77"

write_intro_file() {
  local root_dir="$1"
  cat > "${root_dir}/00_LISEZ_MOI.txt" <<'EOF'
====================================================================
   OPERATION ECLIPSE — L'AFFAIRE DU SERVEUR FANTOME (apti-core)
====================================================================

Agent,

Le serveur principal apti-core a subi une intrusion cette nuit.
J'ai mis les preuves sous scelles dans cette arborescence avant de
securiser les sauvegardes hors-site.

Ta mission : parcourir les 7 dossiers dans l'ordre (01 a 07),
decompresser les preuves, contourner les verrous POSIX, decoder les
messages obfusques et collecter les 7 flags au format APTI{...}.

Tu peux valider chaque flag a tout moment depuis la racine du depot :
  ./verifier_flags.sh <numero_etape> 'APTI{...}'

Commence ton investigation dans le dossier 01_vestibule/ !
— Dr. Lin Torval
EOF
}

write_verifier_script() {
  local target="$1"
  local h1 h2 h3 h4 h5 h6 h7
  h1="$(hash_sha256 "$FLAG_1")"
  h2="$(hash_sha256 "$FLAG_2")"
  h3="$(hash_sha256 "$FLAG_3")"
  h4="$(hash_sha256 "$FLAG_4")"
  h5="$(hash_sha256 "$FLAG_5")"
  h6="$(hash_sha256 "$FLAG_6")"
  h7="$(hash_sha256 "$FLAG_7")"

  cat > "$target" <<EOF
#!/usr/bin/env bash
set -euo pipefail

declare -A EXPECTED_HASHES=(
  [1]="${h1}"
  [2]="${h2}"
  [3]="${h3}"
  [4]="${h4}"
  [5]="${h5}"
  [6]="${h6}"
  [7]="${h7}"
)

if [ "\$#" -ne 2 ]; then
  printf 'Usage : %s <numero_etape 1..7> <flag>\n' "\$0" >&2
  exit 2
fi

step="\$1"
candidate="\$2"
expected="\${EXPECTED_HASHES[\$step]:-}"

if [ -z "\$expected" ]; then
  printf 'Etape inconnue : %s (attendu : 1 a 7)\n' "\$step" >&2
  exit 2
fi

actual="\$(printf '%s' "\$candidate" | sha256sum | cut -d' ' -f1)"
if [ "\$actual" = "\$expected" ]; then
  printf '\\033[1;32m[OK]\\033[0m Flag %s valide !\n' "\$step"
  exit 0
fi

printf '\\033[1;31m[ECHEC]\\033[0m Flag %s incorrect. Verifie le decodage et les espaces.\n' "\$step" >&2
exit 1
EOF
  chmod 0755 "$target"
}

TMP_DIR=""

cleanup() {
  if [ -n "$TMP_DIR" ] && [ -d "$TMP_DIR" ]; then
    chmod -R u+rwx "$TMP_DIR" 2>/dev/null || true
    rm -rf "$TMP_DIR"
  fi
}

main() {
  umask 0022
  TMP_DIR="$(mktemp -d)"
  trap cleanup EXIT

  local root_dir="${TMP_DIR}/enquete_eclipse"
  mkdir -p "$root_dir"

  write_intro_file "$root_dir"
  build_etape_1 "$root_dir" "$FLAG_1"
  build_etape_2 "$root_dir" "$FLAG_2"
  build_etape_3 "$root_dir" "$FLAG_3"
  build_etape_4 "$root_dir" "$FLAG_4"
  build_etape_5 "$root_dir" "$FLAG_5"
  build_etape_6 "$root_dir" "$CLE_ENQUETE" "$IP_ATTAQUANT" "$FLAG_6"
  build_etape_7 "$root_dir" "$CLE_ENQUETE" "$IP_ATTAQUANT" "$FLAG_7"

  local raw_tar="${TMP_DIR}/dossier_scelle.tar"
  tar -cf "$raw_tar" \
    --exclude="enquete_eclipse/03_chambre_forte/sas_securise" \
    -C "$TMP_DIR" "enquete_eclipse"
  tar -rf "$raw_tar" --no-recursion --mode="u=r,go=" \
    -C "$TMP_DIR" "enquete_eclipse/03_chambre_forte/sas_securise"
  tar -rf "$raw_tar" --mode="a=" \
    -C "$TMP_DIR" "enquete_eclipse/03_chambre_forte/sas_securise/dossier_scelle.txt"
  gzip -n -9 -c "$raw_tar" > "${REPO_ROOT}/dossier_scelle.tar.gz"
  write_verifier_script "${REPO_ROOT}/verifier_flags.sh"

  printf 'Archive generee : %s/dossier_scelle.tar.gz\n' "$REPO_ROOT"
  printf 'Verificateur genere : %s/verifier_flags.sh\n' "$REPO_ROOT"
}

main "$@"

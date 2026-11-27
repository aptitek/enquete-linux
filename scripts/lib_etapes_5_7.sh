#!/usr/bin/env bash
set -euo pipefail

write_nginx_base() {
  local target="$1"
  local inject_line="$2"
  local line=1
  {
    printf '# Configuration Nginx - Serveur apti-core\n'
    printf 'worker_processes auto;\n'
    printf 'events { worker_connections 1024; }\n'
    printf 'http {\n'
    printf '    include mime.types;\n'
    printf '    default_type application/octet-stream;\n'
    printf '    sendfile on;\n'
    printf '    keepalive_timeout 65;\n'
    while [ "$line" -le 90 ]; do
      printf '    # Regle de filtrage standard #%03d\n' "$line"
      if [ "$line" -eq 64 ] && [ -n "$inject_line" ]; then
        printf '%s\n' "$inject_line"
      fi
      line=$((line + 1))
    done
    printf '    server {\n'
    printf '        listen 443 ssl;\n'
    printf '        server_name apti-core.internal;\n'
    printf '        root /var/www/apti;\n'
    printf '    }\n'
    printf '}\n'
  } > "$target"
}

build_etape_5() {
  local root_dir="$1"
  local flag_5="$2"
  local dir="${root_dir}/05_sabotage_config"
  mkdir -p "$dir"

  local b64_rev
  b64_rev="$(encode_rev "$(encode_b64 "$flag_5")")"
  local sabotage="    # SABOTAGE_TRACE (reverse + base64): ${b64_rev}"

  write_nginx_base "${dir}/nginx_reference.conf" ""
  write_nginx_base "${dir}/nginx_compromis.conf" "$sabotage"

  cat > "${dir}/rapport_incident.txt" <<'EOF'
=== SABOTAGE DE CONFIGURATION ===
Le fichier nginx_compromis.conf a ete modifie par rapport a nginx_reference.conf.
Compare les deux fichiers avec 'diff -u' pour isoler la ligne injectee.
Attention : la trace est doublement obfusquee (miroir puis Base64 -> rev | base64 -d) !
Piste suivante -> 06_flux_et_journaux/
EOF
}

write_capteur_script() {
  local target="$1"
  local cle_enquete="$2"
  local payload_b64
  payload_b64="$(encode_b64 "CLE_ENQUETE=${cle_enquete}")"

  cat > "$target" <<EOF
#!/usr/bin/env bash
set -euo pipefail

i=1
while [ "\$i" -le 60 ]; do
  printf '[BRUIT-STDERR] Capteur #%02d : interference electromagnetique ignoree\n' "\$i" >&2
  i=\$((i + 1))
done
printf '%s\n' '${payload_b64}'
printf '[BRUIT-STDERR] Fin de rafale parasite (filtre stderr avec 2>/dev/null !)\n' >&2
EOF
  chmod 0755 "$target"
}

write_auth_log() {
  local target="$1"
  local ip_attaquant="$2"
  local flag_6="$3"
  local trace_b64
  trace_b64="$(encode_b64 "$flag_6")"
  local benign_ips=("10.0.1.14" "10.0.1.22" "10.0.2.8" "192.168.10.5" "172.16.4.9")
  local users=("alice" "bob" "charlie" "deploy" "admin" "backup" "guest")

  {
    local i=1
    while [ "$i" -le 180 ]; do
      local ip="${benign_ips[$((i % 5))]}"
      local usr="${users[$((i % 7))]}"
      local min
      min="$(printf '%02d' $((i % 60)))"
      if [ $((i % 9)) -eq 0 ]; then
        printf 'Oct 31 02:%s:11 apti-core sshd[%d]: Failed password for %s from %s port 44120 ssh2\n' \
          "$min" $((1000 + i)) "$usr" "$ip"
      else
        printf 'Oct 31 02:%s:04 apti-core sshd[%d]: Accepted publickey for %s from %s port 51200 ssh2\n' \
          "$min" $((1000 + i)) "$usr" "$ip"
      fi
      i=$((i + 1))
    done

    local a=1
    while [ "$a" -le 47 ]; do
      local sec
      sec="$(printf '%02d' $((a % 60)))"
      printf 'Oct 31 03:14:%s apti-core sshd[%d]: Failed password for invalid user root from %s port 590%02d ssh2\n' \
        "$sec" $((2000 + a)) "$ip_attaquant" "$a"
      a=$((a + 1))
    done

    printf 'Oct 31 03:15:02 apti-core sshd[2099]: Accepted password for root from %s port 59999 ssh2 # trace_b64=%s\n' \
      "$ip_attaquant" "$trace_b64"
  } > "$target"
}

build_etape_6() {
  local root_dir="$1"
  local cle_enquete="$2"
  local ip_attaquant="$3"
  local flag_6="$4"
  local dir="${root_dir}/06_flux_et_journaux"
  mkdir -p "$dir"

  write_capteur_script "${dir}/capteur_flux.sh" "$cle_enquete"
  write_auth_log "${dir}/auth_ssh.log" "$ip_attaquant" "$flag_6"

  cat > "${dir}/briefing_logs.txt" <<'EOF'
=== FLUX STANDARD & JOURNAUX SSH ===
Mission 6a : Execute ./capteur_flux.sh en supprimant stderr (2>/dev/null)
             et decode sa sortie stdout en Base64 pour recuperer CLE_ENQUETE.
Mission 6b : Analyse auth_ssh.log (grep, cut, sort, uniq -c) pour identifier
             l'adresse IP ayant le plus d'echecs 'Failed password'.
             Cherche ensuite la ligne 'Accepted' de cette IP et decode trace_b64 !
Piste suivante -> 07_coffre_final/
EOF
}

write_coffre_decoder() {
  local target="$1"
  cat >> "$target" <<'EOF'
decode_xor_hex() {
  local hex="$1"
  local key="$2"
  local out=""
  local i=0
  local pairs=$(( ${#hex} / 2 ))
  local key_len="${#key}"
  while [ "$i" -lt "$pairs" ]; do
    local pos=$((i * 2))
    local k_idx=$((i % key_len))
    local byte_hex="${hex:pos:2}"
    local k_char="${key:k_idx:1}"
    local b_ord=$((16#$byte_hex))
    local k_ord
    k_ord="$(printf '%d' "'$k_char")"
    local plain_ord=$((b_ord ^ k_ord))
    local hex_char
    hex_char="$(printf '%02x' "$plain_ord")"
    out="${out}$(printf "\\x${hex_char}")"
    i=$((i + 1))
  done
  printf '%s' "$out"
}
EOF
}

write_coffre_script() {
  local target="$1"
  local expected_hash="$2"
  local cipher_hex="$3"

  cat > "$target" <<EOF
#!/usr/bin/env bash
set -euo pipefail

EXPECTED_HASH="${expected_hash}"
CIPHER_HEX="${cipher_hex}"

EOF
  write_coffre_decoder "$target"
  cat >> "$target" <<'EOF'

if [ -z "${CLE_ENQUETE:-}" ]; then
  printf 'Erreur [10] : variable d environnement CLE_ENQUETE absente (pense a export).\n' >&2
  exit 10
fi

if [ "$#" -lt 1 ]; then
  printf 'Erreur [20] : usage -> %s <IP_ATTAQUANT>\n' "$0" >&2
  exit 20
fi

combo="${CLE_ENQUETE}:$1"
actual_hash="$(printf '%s' "$combo" | sha256sum | cut -d' ' -f1)"
if [ "$actual_hash" != "$EXPECTED_HASH" ]; then
  printf 'Erreur [30] : combinaison CLE_ENQUETE + IP invalide.\n' >&2
  exit 30
fi

flag="$(decode_xor_hex "$CIPHER_HEX" "$combo")"
printf '\033[1;32m[COFFRE OUVERT]\033[0m Bravo ! Flag 7 : \033[1;33m%s\033[0m\n' "$flag"
exit 0
EOF
  chmod 0644 "$target"
}

build_etape_7() {
  local root_dir="$1"
  local cle_enquete="$2"
  local ip_attaquant="$3"
  local flag_7="$4"
  local dir="${root_dir}/07_coffre_final"
  mkdir -p "$dir"

  local secret_combo="${cle_enquete}:${ip_attaquant}"
  local expected_hash
  expected_hash="$(hash_sha256 "$secret_combo")"
  local cipher_hex
  cipher_hex="$(encode_xor_hex "$flag_7" "$secret_combo")"

  cat > "${dir}/notice_coffre.txt" <<'EOF'
=== LE COFFRE-FORT FINAL ===
Pour deverrouiller coffre.sh :
1. Rends le script executable (chmod +x).
2. Exporte la variable d'environnement CLE_ENQUETE trouvee a l'etape 6a.
3. Passe l'adresse IP de l'attaquant (etape 6b) en premier argument ($1).
4. Verifie le code de retour ($?) : 0 = succes, 10/20/30 = diagnostic d'erreur !
EOF

  write_coffre_script "${dir}/coffre.sh" "$expected_hash" "$cipher_hex"
}

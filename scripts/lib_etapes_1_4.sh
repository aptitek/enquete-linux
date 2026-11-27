#!/usr/bin/env bash
set -euo pipefail

build_etape_1() {
  local root_dir="$1"
  local flag_1="$2"
  local dir="${root_dir}/01_vestibule"
  mkdir -p "${dir}/.cache_badge"

  local i=1
  while [ "$i" -le 12 ]; do
    local num
    num="$(printf '%02d' "$i")"
    printf 'Note de service #%s : rien a signaler dans le hall.\n' "$num" \
      > "${dir}/note_${num}.txt"
    i=$((i + 1))
  done

  printf 'Rapport A : les badges du personnel ont ete deplaces dans un dossier discret.\n' \
    > "${dir}/rapport_a.txt"
  printf 'Rapport B : pensez a inspecter les fichiers qui commencent par un point.\n' \
    > "${dir}/rapport_b.txt"

  local b=1
  while [ "$b" -le 6 ]; do
    printf 'Badge visiteur #%d : expire.\n' "$b" > "${dir}/.cache_badge/.badge_0${b}.txt"
    b=$((b + 1))
  done

  local rev_flag
  rev_flag="$(encode_rev "$flag_1")"
  cat > "${dir}/.cache_badge/.badge_07.txt" <<EOF
=== BADGE D'ACCES #07 (CONFIDENTIEL) ===
Le suspect a laisse un message dans le miroir du terminal.
Indice : inverse la ligne suivante caractere par caractere (commande 'rev') :

${rev_flag}

Piste suivante -> 02_archives_maquillees/
Le faussaire a deguise ses archives en faux fichiers multimedia.
EOF
}

build_etape_2() {
  local root_dir="$1"
  local flag_2="$2"
  local dir="${root_dir}/02_archives_maquillees"
  local work="${dir}/.build_tmp"
  mkdir -p "$work"

  printf 'Ceci est un simple memo texte sans interet.\n' > "${dir}/memo_bureau.txt"
  printf 'Rappel : sous Linux, une extension ne definit pas le type reel d un fichier.\n' \
    > "${dir}/note_forensique.txt"

  local b64_flag
  b64_flag="$(encode_b64 "$flag_2")"
  cat > "${work}/preuve_brute.txt" <<EOF
=== COUCHE INTERNE ATTEINTE ===
Bravo, tu as demasque les quatre couches d'archives !
Le flag 2 est encode en Base64 ci-dessous :

${b64_flag}

Piste suivante -> 03_chambre_forte/
Le suspect a verrouille le sas avec des permissions POSIX restrictives.
EOF

  gzip -n -c "${work}/preuve_brute.txt" > "${work}/preuve_finale.bin"
  tar -cf "${work}/journal_interne.txt" -C "$work" "preuve_finale.bin"
  xz -c "${work}/journal_interne.txt" > "${work}/document_confidentiel.pdf"
  bzip2 -c "${work}/document_confidentiel.pdf" > "${dir}/photo_vacances.jpg"
  rm -rf "$work"
}

build_etape_3() {
  local root_dir="$1"
  local flag_3="$2"
  local dir="${root_dir}/03_chambre_forte"
  local sas="${dir}/sas_securise"
  mkdir -p "$sas"

  cat > "${dir}/consigne_securite.txt" <<'EOF'
=== CHAMBRE FORTE ===
Le repertoire sas_securise/ refuse l'entree meme a son proprietaire.
Rappel POSIX : quel bit de permission autorise la traversee (cd) d'un repertoire ?
Une fois a l'interieur, un fichier verrouille en mode 000 t'attend.
EOF

  local rot_flag
  rot_flag="$(encode_rot13 "$flag_3")"
  cat > "${sas}/dossier_scelle.txt" <<EOF
=== DOSSIER SCELLE DE LA CHAMBRE FORTE ===
Les portes POSIX se sont ouvertes !
Le flag 3 a ete decale de 13 positions dans l'alphabet (ROT13 -> commande 'tr') :

${rot_flag}

Piste suivante -> 04_inodes_et_liens/
Inspecte les liens symboliques et trouve le jumeau d'inode parmi les archives.
EOF

  chmod 0644 "${sas}/dossier_scelle.txt"
  chmod 0755 "$sas"
}

build_etape_4() {
  local root_dir="$1"
  local flag_4="$2"
  local dir="${root_dir}/04_inodes_et_liens"
  mkdir -p "${dir}/salle_archives" "${dir}/.coffre_temoin"

  local i=1
  while [ "$i" -le 25 ]; do
    local num
    num="$(printf '%02d' "$i")"
    printf 'Archive #%s : document de routine, aucun lien physique associe.\n' "$num" \
      > "${dir}/salle_archives/archive_${num}.txt"
    touch -t 202510151200 "${dir}/salle_archives/archive_${num}.txt"
    i=$((i + 1))
  done

  local b32_flag
  b32_flag="$(encode_b32 "$flag_4")"
  cat > "${dir}/salle_archives/archive_17.txt" <<EOF
=== JUMEAU D'INODE IDENTIFIE ===
Ce fichier partage exactement le meme inode qu'un fichier cache (Nlinks = 2).
Le flag 4 est encode en Base32 (commande 'base32 -d') :

${b32_flag}

Suis le lien symbolique 'direction_suivante' pour continuer l'enquete !
EOF

  touch -t 202510312359 "${dir}/salle_archives/archive_17.txt"
  ln "${dir}/salle_archives/archive_17.txt" "${dir}/.coffre_temoin/jumeau.txt"

  cat > "${dir}/.note_inodes.txt" <<'EOF'
=== INDICE DES INODES ===
Parmi les 25 fichiers de salle_archives/, un seul possede un lien physique (Nlinks = 2)
avec un fichier cache dans ce dossier, et une date de modification suspecte (31 oct 2025).
Explore avec : ls -li, stat, ou find . -links 2
EOF

  ln -s ".note_inodes.txt" "${dir}/indice_lien"
  ln -s "/introuvable/fausse_piste_leurre" "${dir}/fausse_piste"
  ln -s "../05_sabotage_config" "${dir}/direction_suivante"
}

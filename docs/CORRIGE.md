# Corrigé Enseignant — Opération Éclipse (Branche `coryg`)

Ce document accompagne la branche `coryg` et fournit :
- la solution complète étape par étape avec variantes de commandes ;
- les 7 flags en clair et les secrets intermédiaires ;
- les scripts de génération (`scripts/generer_enquete.sh`) et de test automatisé (`scripts/tester_enquete.sh`).

## Récapitulatif des 7 flags & secrets

| Étape | Obfuscation / Mécanisme | Flag / Secret |
| :---: | :--- | :--- |
| 1 | Fichier caché + miroir (`rev`) | `APTI{l_ombre_se_cache_dans_les_points}` |
| 2 | `bzip2` → `xz` → `tar` → `gzip` + Base64 | `APTI{les_extensions_mentent_file_dit_vrai}` |
| 3 | `chmod 0400` dossier + `0000` fichier + ROT13 | `APTI{chmod_ouvre_les_portes_posix}` |
| 4 | Hardlink (`Nlinks=2`), `mtime` + Base32 | `APTI{un_inode_deux_noms_meme_destin}` |
| 5 | `diff -u` + Base64 inversé (`rev \| base64 -d`) | `APTI{diff_revele_le_moindre_sabotage}` |
| 6a | `2>/dev/null` + Base64 | `CLE_ENQUETE=ECLIPSE-42-POSIX` |
| 6b | Pipeline logs SSH + Base64 | IP `198.51.100.77` · `APTI{les_logs_ne_mentent_jamais}` |
| 7 | `chmod +x` + `export` + `$1` + XOR-hex | `APTI{enquete_resolue_maitre_du_shell}` |

---

## Solutions détaillées par étape

### Étape 0 — Ouverture du scellé

```bash
tar -xzf dossier_scelle.tar.gz
cd enquete_eclipse
cat 00_LISEZ_MOI.txt
```

### Étape 1 — L'Ombre dans le Vestibule (Briques 2.1 & 2.2)

```bash
cd 01_vestibule
cat rapport_*.txt
ls -la
ls -la .cache_badge/
cat .cache_badge/.badge_07.txt
grep -E '^}' .cache_badge/.badge_07.txt | rev
```

- **Résultat** : `APTI{l_ombre_se_cache_dans_les_points}`
- **Piège fréquent** : oublier `-a` sur `ls` et ne pas voir `.cache_badge/` ni `.badge_07.txt`.

### Étape 2 — Les Poupées Russes du Faussaire (Briques 2.2 & 7.2)

```bash
cd ../02_archives_maquillees
file photo_vacances.jpg        # bzip2 compressed data
bzcat photo_vacances.jpg > couche1
file couche1                   # XZ compressed data
xzcat couche1 > couche2
file couche2                   # POSIX tar archive
tar -xf couche2
file preuve_finale.bin         # gzip compressed data
zcat preuve_finale.bin
```

Décodage du Base64 extrait :

```bash
printf '%s' 'QVBUSHtsZXNfZXh0ZW5zaW9uc19tZW50ZW50X2ZpbGVfZGl0X3ZyYWl9' | base64 -d
echo
```

- **Résultat** : `APTI{les_extensions_mentent_file_dit_vrai}`
- **Variante** : renommer avec `mv` vers `.bz2`, `.xz`, `.tar`, `.gz` pour utiliser `bunzip2`, `unxz`, `gunzip` (attention : `bzip2 -d` et `xz -d` refusent les extensions inconnues sans renommage ou sans `-c` / `bzcat` / `xzcat`).

### Étape 3 — La Chambre Verrouillée (Briques 4.2 & 3.3)

```bash
cd ../03_chambre_forte
ls -ld sas_securise            # dr-------- (pas de bit x -> cd interdit)
chmod u+x sas_securise         # ou chmod 700 sas_securise
cd sas_securise
ls -l dossier_scelle.txt       # ---------- (mode 0000)
chmod u+r dossier_scelle.txt   # ou chmod 600 dossier_scelle.txt
cat dossier_scelle.txt
printf '%s\n' 'NCGV{puzbq_bhier_yrf_cbegrf_cbfvk}' | tr 'A-Za-z' 'N-ZA-Mn-za-m'
```

*(Utiliser la chaîne ROT13 exacte affichée dans `dossier_scelle.txt`.)*

- **Résultat** : `APTI{chmod_ouvre_les_portes_posix}`
- **Point pédagogique** : sur un répertoire, `r` permet de lister les noms mais seul `x` autorise la traversée (`cd`) et l'accès aux inodes enfants (`stat`).

### Étape 4 — Le Jumeau d'Inode & le Fantôme (Brique 2.3)

```bash
cd ../../04_inodes_et_liens
ls -la                         # fausse_piste est un symlink brise
cat indice_lien
find salle_archives -type f -links 2
ls -li salle_archives/archive_17.txt .coffre_temoin/jumeau.txt
stat salle_archives/archive_17.txt
grep -E '^[A-Z2-7=]{20,}$' salle_archives/archive_17.txt | base32 -d
echo
readlink direction_suivante    # ../05_sabotage_config
```

- **Résultat** : `APTI{un_inode_deux_noms_meme_destin}`
- **Point pédagogique** : `archive_17.txt` et `.coffre_temoin/jumeau.txt` partagent exactement le même numéro d'inode (`Links: 2`), contrairement aux liens symboliques (`indice_lien`, `fausse_piste`, `direction_suivante`) qui ont leur propre inode.

### Étape 5 — Le Sabotage Silencieux (Briques 3.1 & 3.2)

```bash
cd ../05_sabotage_config
diff -u nginx_reference.conf nginx_compromis.conf
```

Décodage de la trace en pipeline (`rev | base64 -d`) :

```bash
diff -u nginx_reference.conf nginx_compromis.conf \
  | grep -E '^\+.*SABOTAGE_TRACE' \
  | awk '{print $NF}' \
  | rev \
  | base64 -d
echo
```

- **Résultat** : `APTI{diff_revele_le_moindre_sabotage}`

### Étape 6 — Dans le Brouillard des Flux & Journaux (Briques 3.2, 3.3 & 8.2)

**Mission 6a — Filtrage de `stderr` :**

```bash
cd ../06_flux_et_journaux
./capteur_flux.sh 2>/dev/null | base64 -d
echo
# -> CLE_ENQUETE=ECLIPSE-42-POSIX
```

**Mission 6b — Enquête SSH :**

```bash
grep -E 'Failed password' auth_ssh.log \
  | grep -oE 'from [0-9]+\.[0-9]+\.[0-9]+\.[0-9]+' \
  | cut -d' ' -f2 \
  | sort \
  | uniq -c \
  | sort -rn \
  | head -n 5
# -> 47 198.51.100.77

grep -E 'Accepted password.*198\.51\.100\.77' auth_ssh.log
# Extraire trace_b64=... puis :
grep -E 'Accepted password.*198\.51\.100\.77' auth_ssh.log \
  | sed -E 's/.*trace_b64=([^ ]+).*/\1/' \
  | base64 -d
echo
```

- **Résultat** : `APTI{les_logs_ne_mentent_jamais}`

### Étape 7 — Le Coffre-Fort Final (Briques 6.1, 6.2 & 6.3)

```bash
cd ../07_coffre_final
chmod +x coffre.sh

# Diagnostic des codes de retour ($?)
./coffre.sh ; echo $?                         # 10 (CLE_ENQUETE absente)
export CLE_ENQUETE="ECLIPSE-42-POSIX"
./coffre.sh ; echo $?                         # 20 (argument $1 manquant)
./coffre.sh 1.2.3.4 ; echo $?                 # 30 (mauvaise IP)

# Ouverture finale
./coffre.sh 198.51.100.77 ; echo $?           # 0 + Flag 7
```

- **Résultat** : `APTI{enquete_resolue_maitre_du_shell}`

---

## Régénération & tests (côté enseignant)

Pour modifier les flags ou le scénario, édite `scripts/generer_enquete.sh` (ou `scripts/lib_etapes_*.sh`), puis exécute :

```bash
./scripts/generer_enquete.sh
./scripts/tester_enquete.sh
```

- `generer_enquete.sh` régénère `dossier_scelle.tar.gz` et `verifier_flags.sh` (avec les nouveaux hashes SHA-256).
- `tester_enquete.sh` extrait l'archive dans un dossier temporaire, joue toutes les commandes étudiantes de l'étape 1 à 7 et vérifie les 7 flags ainsi que les codes d'erreur.
- **Synchronisation vers `main`** : après régénération sur `coryg`, reporte uniquement `README.md`, `dossier_scelle.tar.gz` et `verifier_flags.sh` sur `main` (ne jamais fusionner `CORRIGE.md` ni `scripts/` dans `main`).

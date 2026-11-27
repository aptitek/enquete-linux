# Opération Éclipse — Enquête Mystère GNU/Linux

> **Briefing de mission** — Cette nuit, le serveur principal `apti-core` a subi une intrusion silencieuse. Avant de mettre les sauvegardes hors-site à l'abri, le **Dr. Lin Torval** a placé les preuves sous scellés dans `dossier_scelle.tar.gz`.
>
> **Ton objectif** : explorer l'archive en **7 étapes**, disséquer des fichiers maquillés, déverrouiller des permissions POSIX, démasquer des obfuscations (`rev`, `base64`, `ROT13`, `base32`, XOR) et récupérer les **7 flags** au format `APTI{...}`.

## Notions du cursus mobilisées

Ce TP met en pratique les briques du parcours [modules.apti.space/?focus=linux](https://modules.apti.space/?focus=linux) :

| Étape | Titre de la piste | Briques du cursus | Commandes clés |
| :--- | :--- | :--- | :--- |
| **0** | Ouverture du scellé | 2.1, 7.2 | `pwd`, `ls -la`, `tar -xzf`, `cd` |
| **1** | L'Ombre dans le Vestibule | 2.1, 2.2 | `ls -la`, jokers (`*`, `?`), `rev` |
| **2** | Les Poupées Russes du Faussaire | 2.2, 7.2 | `file`, `bzip2`/`bzcat`, `xz`/`xzcat`, `tar`, `gzip`/`zcat`, `base64 -d` |
| **3** | La Chambre Verrouillée | 4.2, 3.3 | `chmod` (symbolique/octal), `rwx` dossier vs fichier, `tr` |
| **4** | Le Jumeau d'Inode & le Fantôme | 2.3 | `ls -li`, `stat`, `find -links`, `readlink`, `base32 -d` |
| **5** | Le Sabotage Silencieux | 3.1, 3.2 | `diff -u`, pipes `\|`, `rev`, `base64 -d` |
| **6** | Dans le Brouillard des Flux & Journaux | 3.2, 3.3, 8.2 | `2>/dev/null`, `grep -E`, `cut`, `sort`, `uniq -c`, `base64 -d` |
| **7** | Le Coffre-Fort Final | 6.1, 6.2, 6.3 | `chmod +x`, `export`, arguments `$1`, code de retour `$?` |

> **Règle d'or** : aucun `sudo` n'est nécessaire. En cas de doute sur une option, utilise `man <commande>` ou `<commande> --help` (Brique 1.3).

---

## Étape 0 — Ouverture du scellé judiciaire

1. Vérifie où tu te trouves (`pwd`) et liste le contenu du dépôt (`ls -la`).
2. Extrais l'archive scellée :
   ```bash
   tar -xzf dossier_scelle.tar.gz
   ```
3. Entre dans le dossier `enquete_eclipse/` et lis `00_LISEZ_MOI.txt`.

### Validation automatique de tes flags

À chaque étape, vérifie immédiatement ton flag depuis la racine du dépôt :

```bash
./verifier_flags.sh <numero_etape> 'APTI{...}'
```

*(Le script ne contient que des empreintes SHA-256 : impossible de tricher en le lisant !)*

---

## Étape 1 — L'Ombre dans le Vestibule (`01_vestibule/`)

- Explore le dossier `01_vestibule/` et lis les rapports `rapport_*.txt` à l'aide d'un joker (*globbing*).
- Un dossier caché et des fichiers cachés s'y dissimulent (`ls -la`).
- Le bon badge contient un message écrit **en miroir** : utilise la commande `rev` pour révéler le **Flag 1**.

## Étape 2 — Les Poupées Russes du Faussaire (`02_archives_maquillees/`)

- Le suspect a renommé ses archives en faux fichiers multimédia (`photo_vacances.jpg`, etc.).
- **Ne te fie jamais à l'extension !** Interroge les octets magiques (*magic bytes*) avec `file`.
- Décompresse les **4 couches** successives (`bzip2`, `xz`, `tar`, `gzip`) en vérifiant `file` à chaque étape.
- Le document final contient le **Flag 2** encodé en **Base64** (`base64 -d`).

## Étape 3 — La Chambre Verrouillée (`03_chambre_forte/`)

- Lis `consigne_securite.txt`, puis tente d'entrer dans `sas_securise/`. Pourquoi Linux te refuse-t-il l'accès ?
- Inspecte les droits avec `ls -ld sas_securise` et corrige le bit manquant avec `chmod` (Brique 4.2 : différence entre `r` et `x` sur un répertoire).
- À l'intérieur, `dossier_scelle.txt` est en mode `0000` (`----------`). Rends-le lisible avec `chmod`.
- Le **Flag 3** est chiffré en **ROT13** (décalage de 13 lettres) : décode-le avec `tr` !

## Étape 4 — Le Jumeau d'Inode & le Fantôme (`04_inodes_et_liens/`)

- Observe les liens symboliques dans `04_inodes_et_liens/` avec `ls -la` et `readlink`. L'un d'eux est brisé (*dangling symlink*) ; un autre mène à l'indice.
- Dans `salle_archives/`, 25 fichiers semblent anodins, mais **un seul** partage son inode avec un fichier caché (**lien physique**, `Nlinks = 2`) et possède une date `mtime` suspecte.
- Identifie-le avec `ls -li`, `stat` ou `find . -links 2`.
- Le **Flag 4** s'y trouve encodé en **Base32** (`base32 -d`). Suis ensuite le lien `direction_suivante`.

## Étape 5 — Le Sabotage Silencieux (`05_sabotage_config/`)

- Compare `nginx_reference.conf` et `nginx_compromis.conf` avec `diff -u`.
- La ligne injectée par l'intrus contient une trace **doublement obfusquée** : inversée puis encodée en Base64.
- Enchaîne les commandes dans un pipeline (`|`) pour décoder le **Flag 5**.

## Étape 6 — Dans le Brouillard des Flux & Journaux (`06_flux_et_journaux/`)

- **Mission 6a (Flux standard)** : lance `./capteur_flux.sh`. Le terminal est noyé sous du bruit parasite envoyé sur `stderr` (descripteur `2`). Redirige `stderr` vers `/dev/null` et décode `stdout` en Base64 pour obtenir la clé `CLE_ENQUETE`.
- **Mission 6b (Enquête SSH)** : analyse `auth_ssh.log` à l'aide d'un pipeline (`grep -E`, `cut`, `sort`, `uniq -c`, `sort -rn`) pour identifier l'**adresse IP** responsable du plus grand nombre d'échecs `Failed password`.
- Cherche ensuite la ligne `Accepted password` de cette IP et décode `trace_b64` en Base64 pour obtenir le **Flag 6**.

## Étape 7 — Le Coffre-Fort Final (`07_coffre_final/`)

- Lis `notice_coffre.txt` et inspecte les permissions de `coffre.sh`.
- Rends le script exécutable (`chmod +x coffre.sh`).
- Teste le comportement des codes de retour (`echo $?`) si tu oublies la variable d'environnement ou l'argument.
- Exporte la variable `CLE_ENQUETE` (trouvée en 6a) avec `export`, puis lance `./coffre.sh <IP_ATTAQUANT>` (trouvée en 6b) pour déchiffrer le **Flag 7** et clore l'enquête !

---

## Carnet de bord de l'enquêteur

| Étape | Notion principale | Flag validé (`./verifier_flags.sh`) |
| :---: | :--- | :--- |
| 1 | Fichiers cachés & `rev` | `APTI{...}` |
| 2 | `file`, `tar`, `bzip2`/`xz`/`gzip` & Base64 | `APTI{...}` |
| 3 | Permissions POSIX `chmod` & ROT13 (`tr`) | `APTI{...}` |
| 4 | Inodes, liens physiques/symboliques & Base32 | `APTI{...}` |
| 5 | Comparaison `diff` & pipeline `rev \| base64 -d` | `APTI{...}` |
| 6 | Flux `2>/dev/null` & analyse de logs SSH | `APTI{...}` |
| 7 | `chmod +x`, `export`, `$1` & `$?` | `APTI{...}` |

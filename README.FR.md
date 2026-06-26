# Guide complet — base64-chunk-stream

> **À qui s'adresse ce guide ?**
> À toute personne qui n'a jamais entendu parler de Base64, qui débute en
> ligne de commande, ou qui veut simplement comprendre pourquoi cet outil
> existe et comment s'en servir en toute confiance.
> Aucun prérequis n'est supposé. Tout est expliqué depuis le début.

---

## Table des matières

- [Partie 1 — Qu'est-ce que Base64 ?](#partie-1--quest-ce-que-base64-)
- [Partie 2 — Pourquoi encoder en Base64 ?](#partie-2--pourquoi-encoder-en-base64-)
- [Partie 3 — Le problème de mémoire avec les gros fichiers](#partie-3--le-problème-de-mémoire-avec-les-gros-fichiers)
- [Partie 4 — La solution : le traitement en flux](#partie-4--la-solution--le-traitement-en-flux)
- [Partie 5 — Installation pas à pas](#partie-5--installation-pas-à-pas)
- [Partie 6 — Utilisation concrète](#partie-6--utilisation-concrète)
- [Partie 7 — Comprendre les options avancées](#partie-7--comprendre-les-options-avancées)
- [Partie 8 — Foire aux questions](#partie-8--foire-aux-questions)

---

## Partie 1 — Qu'est-ce que Base64 ?

### 1.1 Les données binaires et le texte

Tous les fichiers stockés sur un ordinateur sont composés d'octets.
Un octet est une séquence de 8 bits, et chaque bit vaut soit `0` soit `1`.
Cela donne 2⁸ = **256 valeurs possibles** par octet (de 0 à 255).

Certains systèmes, notamment les e-mails (protocole SMTP), les URL ou
certaines API web, ne savent transporter que du texte lisible — c'est-à-dire
des caractères comme des lettres, des chiffres et quelques symboles.
Ils ne savent pas gérer des octets dont la valeur est, par exemple, 200 ou
07, car ceux-ci correspondent à des caractères de contrôle invisibles qui
peuvent perturber le transport.

C'est pour résoudre ce problème qu'on a inventé Base64.

### 1.2 L'idée fondamentale

Base64 est un système d'encodage qui transforme n'importe quelle suite
d'octets (donc n'importe quel fichier) en une chaîne de caractères
n'utilisant **que 64 symboles** :

- Les 26 lettres majuscules : `A` à `Z`
- Les 26 lettres minuscules : `a` à `z`
- Les 10 chiffres : `0` à `9`
- Le signe `+` et le signe `/`
- Le signe `=` (utilisé uniquement en fin de chaîne pour le rembourrage)

Ces 64 symboles sont tous présents dans n'importe quel système de
texte occidental. Un message Base64 peut donc traverser n'importe
quel canal prévu pour du texte sans être altéré.

### 1.3 Le mécanisme mathématique

Voici comment fonctionne la conversion, étape par étape.

**Étape 1 — Lire les octets par groupes de 3.**

Chaque groupe de 3 octets représente 3 × 8 = **24 bits** au total.

Imaginons trois octets quelconques dont les valeurs décimales sont
77, 97 et 110. En binaire, ils s'écrivent :

```text
77  →  01001101
97  →  01100001
110 →  01101110
```

Mis bout à bout, on obtient la séquence de 24 bits :

```text
010011010110000101101110
```

**Étape 2 — Découper ces 24 bits en 4 groupes de 6 bits.**

Pourquoi 6 bits ? Parce que 2⁶ = 64, ce qui correspond exactement aux
64 symboles de l'alphabet Base64.

```text
010011  010110  000101  101110
  19      22       5      46
```

**Étape 3 — Associer chaque groupe de 6 bits à un caractère.**

La table de référence Base64 (RFC 4648) associe chaque valeur de 0 à 63
à un symbole :

| Valeur | Caractère | Valeur | Caractère |
| --- | --- | --- | --- |
| 0 | A | 32 | g |
| 1 | B | 33 | h |
| 5 | F | 46 | u |
| 19 | T | 22 | W |
| … | … | … | … |

Nos quatre valeurs (19, 22, 5, 46) donnent donc : **T, W, F, u** → `TWFu`.

> Pour vérifier : `echo -n "Man" | openssl base64` affiche `TWFu`.
> « Man » en ASCII a bien les valeurs 77, 97, 110. Le calcul est exact.

#### Résumé du ratio de taille

Trois octets deviennent quatre caractères. Le facteur d'agrandissement est
donc exactement 4/3, soit environ **33 % de plus** que la taille d'origine.
Un fichier de 1 Go encodé en Base64 produira un fichier d'environ 1,33 Go.

C'est le seul inconvénient de Base64 : la taille augmente. En échange,
le contenu devient transportable partout.

---

## Partie 2 — Pourquoi encoder en Base64 ?

### 2.1 Cas d'usage classiques

Voici les situations concrètes où Base64 est utilisé :

**Les pièces jointes d'e-mail.** Le protocole SMTP, conçu dans les
années 1980, ne transporte que du texte. Quand vous envoyez une photo ou
un PDF en pièce jointe, votre logiciel de messagerie l'encode automatiquement
en Base64 avant de l'insérer dans le corps du message. Le serveur destinataire
le décode et reconstitue le fichier original.

**Les API web (JSON, XML).** Les formats JSON et XML sont des formats texte.
Si une API doit transmettre une image, un certificat ou un fichier binaire,
elle l'encode en Base64 et l'insère comme une simple valeur de texte dans
le document JSON ou XML.

**Les URLs.** Certains caractères comme `/`, `+`, `?` ou `&` ont une
signification spéciale dans une URL. Pour inclure des données binaires dans
une URL, on les encode en Base64 (variante « URL-safe » qui remplace `+` par
`-` et `/` par `_`).

**Les certificats et clés cryptographiques.** Les fichiers `.pem` que vous
avez peut-être aperçus lors de la configuration d'un serveur web contiennent
des données binaires encodées en Base64 entre des lignes comme
`-----BEGIN CERTIFICATE-----` et `-----END CERTIFICATE-----`.

**Les pipelines CI/CD.** Dans GitHub Actions ou GitLab CI, pour stocker un
secret binaire (clé SSH, keystore Android) dans une variable d'environnement
(qui est du texte), on l'encode en Base64.

### 2.2 Ce que Base64 n'est pas

Base64 n'est **pas** du chiffrement. Il n'y a aucun secret, aucune clé,
aucune protection. N'importe qui qui reçoit une chaîne Base64 peut la décoder
instantanément. Base64 est un format d'encodage, pas un mécanisme de sécurité.

---

## Partie 3 — Le problème de mémoire avec les gros fichiers

### 3.1 Comment fonctionne un encodeur classique

La plupart des commandes Base64 disponibles sur un système (comme la commande
`base64` intégrée à macOS ou Linux) fonctionnent de la manière suivante :

1. Ouvrir le fichier source.
2. Lire **l'intégralité du fichier** en mémoire vive (RAM).
3. Encoder tout le contenu.
4. Écrire le résultat.

Cette approche fonctionne parfaitement pour des fichiers de quelques
mégaoctets. Mais elle devient catastrophique pour de gros fichiers.

### 3.2 Le mur de la RAM

Imaginons un serveur de sauvegarde modeste avec 512 Mo de RAM.
Vous devez encoder une sauvegarde de base de données de 8 Go.

Avec un encodeur classique :

- Le système tente de charger 8 Go en RAM.
- Le serveur n'en a que 512 Mo.
- Le système d'exploitation utilise l'espace d'échange disque (swap),
  ce qui est des dizaines à des centaines de fois plus lent.
- Dans le pire cas, le système manque de mémoire et tue le processus.

Ce problème est réel et fréquent dans les environnements de production
avec des sauvegardes volumineuses, des exports de bases de données,
ou des fichiers multimédia bruts.

### 3.3 Mesurer le problème

Sur macOS, on peut mesurer la mémoire maximale utilisée par un processus
avec `/usr/bin/time -l`. Si vous testiez un encodeur classique sur un
fichier de 1 Go, vous observeriez un pic de RAM proche de 1 Go (voire
1,33 Go pour le fichier encodé simultanément en mémoire).

---

## Partie 4 — La solution : le traitement en flux

### 4.1 L'analogie du tuyau d'eau

Imaginez que vous devez transvaser un lac de 10 000 litres d'eau dans un
autre bassin. Deux approches existent :

- **Approche naïve** : construire un gigantesque camion-citerne de 10 000
  litres, le remplir entièrement, le déplacer, le vider.
- **Approche flux** : poser un tuyau entre les deux bassins et laisser l'eau
  s'écouler en permanence par petites quantités.

Le tuyau ne contient jamais qu'une infime quantité d'eau à la fois, mais au
bout du compte, la totalité du lac a été transvasée.

Le traitement en flux (streaming) applique exactement ce principe aux données
informatiques.

### 4.2 Comment fonctionne base64-chunk-stream

Ce script utilise deux outils POSIX universels :

**`dd`** (disk dump) est un outil bas niveau pour lire et écrire des blocs
de données. On lui indique un fichier source et une taille de bloc. Il lit
exactement ce nombre d'octets, puis s'arrête. On peut l'appeler en boucle
pour lire un fichier morceau par morceau.

**`openssl base64 -A`** encode en Base64 ce qu'il reçoit sur son entrée
standard, sans jamais stocker quoi que ce soit en mémoire au-delà du
morceau en cours de traitement.

La commande centrale du script est la suivante :

```bash
dd bs=65536 if="fichier_source" 2>/dev/null | openssl base64 -A > "fichier_sortie"
```

Décortiquons-la :

- `dd bs=65536 if="fichier_source"` : lit le fichier source par blocs de
  65 536 octets (64 Ko) et envoie chaque bloc sur sa sortie standard.
- `|` : le symbole « pipe » redirige la sortie de `dd` directement vers
  l'entrée d'`openssl`, sans passer par un fichier temporaire.
- `openssl base64 -A` : encode en Base64 ce qu'il reçoit, l'option `-A`
  désactivant les sauts de ligne automatiques pour obtenir une sortie
  sur une seule ligne.
- `> "fichier_sortie"` : redirige le résultat vers le fichier de destination.

À tout moment, seuls 64 Ko de données sont présents en mémoire. Que le
fichier source fasse 100 Mo ou 100 Go, la consommation RAM reste identique.

### 4.3 Pourquoi 64 Ko ?

La valeur de 64 Ko (65 536 octets) est un choix pragmatique.

65 536 = 2¹⁶. Les puissances de 2 s'alignent naturellement sur
l'architecture des processeurs et des systèmes d'exploitation, ce qui évite
des copies inutiles en mémoire lors des transferts entre le noyau du système
et le processus utilisateur (buffers noyau, pages mémoire de 4 Ko).

Cette taille est aussi un multiple de 3 : 65 536 / 3 = 21 845,33 — ce
n'est pas un entier exact, ce qui pourrait théoriquement créer des problèmes
de rembourrage (`=`) en milieu de fichier. En pratique, OpenSSL gère
correctement ce cas, et les tests d'intégrité inclus dans le script le
vérifient automatiquement.

On peut modifier cette valeur via la variable d'environnement `CHUNK_SIZE`
si on souhaite expérimenter.

---

## Partie 5 — Installation pas à pas

### 5.1 Prérequis

Avant de commencer, assurez-vous que votre système dispose des outils
suivants. Sur macOS (avec les outils de développement Apple ou Homebrew)
et sur toutes les distributions Linux courantes (Ubuntu, Debian, Alpine),
ces outils sont installés par défaut.

Pour vérifier :

```bash
command -v openssl && echo "openssl OK" || echo "openssl manquant"
command -v dd      && echo "dd OK"      || echo "dd manquant"
command -v git     && echo "git OK"     || echo "git manquant"
```

### 5.2 Cloner le dépôt

```bash
git clone https://github.com/YOUR_USERNAME/base64-chunk-stream.git
cd base64-chunk-stream
```

Cette commande télécharge une copie locale du projet. Le dossier créé
contient le script principal dans `lib/base64-stream.sh`.

### 5.3 Lancer l'installation

```bash
./lib/base64-stream.sh --install
```

Ce que fait cette commande :

1. Crée le dossier `~/.local/bin/` s'il n'existe pas.
2. Crée le dossier `~/.t2_state/base64-stream/` pour noter que
   l'installation a eu lieu.
3. Crée un lien symbolique `~/.local/bin/b64s` qui pointe vers le script.
4. Lance automatiquement un auto-test d'intégrité.

**Sortie attendue :**

```text
[T2:base64-stream] auto-test en cours...
[T2:base64-stream] ok auto-test PASSED
[T2:base64-stream] ok installe -> /Users/votre_nom/.local/bin/b64s
```

### 5.4 Ajouter ~/.local/bin au PATH

Si la commande `b64s` n'est pas reconnue après l'installation, c'est que
`~/.local/bin` n'est pas dans votre `PATH`. Pour y remédier, ajoutez cette
ligne à la fin de votre fichier `~/.zshrc` (macOS) ou `~/.bashrc` (Linux) :

```bash
export PATH="$HOME/.local/bin:$PATH"
```

Puis rechargez la configuration :

```bash
source ~/.zshrc   # sur macOS avec zsh
# ou
source ~/.bashrc  # sur Linux avec bash
```

### 5.5 Vérifier que l'installation est réussie

```bash
b64s --self-test
```

Si vous voyez `ok auto-test PASSED`, l'outil est prêt à l'emploi.

---

## Partie 6 — Utilisation concrète

### 6.1 Encoder un fichier

```bash
b64s encode fichier_source fichier_destination.b64
```

**Exemple :**

```bash
b64s encode sauvegarde.sql sauvegarde.b64
```

Si vous omettez le fichier de destination, le résultat est affiché dans
le terminal (utile pour le piping vers une autre commande).

### 6.2 Décoder un fichier

```bash
b64s decode fichier_source.b64 fichier_destination
```

**Exemple :**

```bash
b64s decode sauvegarde.b64 sauvegarde_restauree.sql
```

### 6.3 Vérifier l'intégrité après un aller-retour complet

La commande `cmp` compare deux fichiers octet par octet. Si elle ne
produit aucune sortie, les fichiers sont identiques.

```bash
# Encoder
b64s encode original.bin encoded.b64

# Décoder
b64s decode encoded.b64 restored.bin

# Comparer
cmp original.bin restored.bin && echo "Identiques — aucune perte de données"
```

### 6.4 Utiliser les pipes

Le pipe (`|`) est l'opérateur qui connecte la sortie d'une commande à
l'entrée d'une autre. `b64s` s'y intègre naturellement :

```bash
# Encoder et envoyer directement par SSH vers un serveur distant
b64s encode archive.tar | ssh utilisateur@serveur "cat > archive.b64"

# Décoder un flux Base64 et le traiter avec jq (traitement JSON)
b64s decode payload.b64 | jq .
```

### 6.5 Exemple complet avec un gros fichier

```bash
# Générer un fichier de test de 1 Go rempli de données aléatoires
dd if=/dev/urandom of=/tmp/gros_fichier.bin bs=1M count=1024

# Encoder (observer le temps écoulé)
time b64s encode /tmp/gros_fichier.bin /tmp/gros_fichier.b64

# Décoder
b64s decode /tmp/gros_fichier.b64 /tmp/gros_fichier.restaure

# Vérifier l'intégrité bit à bit
cmp /tmp/gros_fichier.bin /tmp/gros_fichier.restaure \
  && echo "Intégrité confirmée"

# Nettoyer
rm -f /tmp/gros_fichier.bin /tmp/gros_fichier.b64 /tmp/gros_fichier.restaure
```

---

## Partie 7 — Comprendre les options avancées

### 7.1 La variable CHUNK_SIZE

Par défaut, le script lit des blocs de 65 536 octets (64 Ko).
On peut modifier cette valeur pour l'adapter à l'environnement :

```bash
# Blocs de 128 Ko — légèrement plus rapide sur des disques SSD rapides
CHUNK_SIZE=$((128 * 1024)) b64s encode gros.bin gros.b64

# Blocs de 32 Ko — utile sur des systèmes très contraints en RAM
CHUNK_SIZE=$((32 * 1024)) b64s encode gros.bin gros.b64
```

La syntaxe `$((128 * 1024))` est une évaluation arithmétique Bash.
Elle calcule 128 × 1024 = 131 072 avant de passer la valeur au script.

### 7.2 Le répertoire d'état T2_STATE_DIR

L'installation crée un fichier marqueur dans `~/.t2_state/base64-stream/`.
Ce mécanisme d'idempotence permet de relancer l'installation sans crainte :
si le marqueur existe déjà, le script saute l'installation et affiche
simplement « déjà installé ».

C'est utile dans les scripts de bootstrap automatisés, où on ne sait pas
à l'avance si l'outil est déjà installé.

### 7.3 Le mode source

Le script peut être chargé dans un autre script Bash sans s'exécuter
(comportement par défaut quand on lance un script directement) :

```bash
export _T2_SOURCE_MODE=1
source ./lib/base64-stream.sh
unset _T2_SOURCE_MODE

# Les fonctions sont maintenant disponibles directement
b64s::encode fichier.bin fichier.b64
b64s::decode fichier.b64 fichier.restaure
```

Ce mode est utilisé pour intégrer le script dans des frameworks
de bootstrap comme `t2-linux-workbench-laboratory`.

---

## Partie 8 — Foire aux questions

### Pourquoi ne pas utiliser la commande base64 déjà présente sur le système ?

La commande `base64` native de macOS et de la plupart des systèmes Linux
ne traite pas les fichiers en flux. Elle charge l'intégralité du fichier
en mémoire. Pour des fichiers de quelques mégaoctets, la différence est
imperceptible. Pour des fichiers de plusieurs gigaoctets, elle peut rendre
le système inutilisable.

### Est-ce que les données encodées sont sécurisées ?

Non. Base64 n'est pas du chiffrement. N'importe qui peut décoder une chaîne
Base64. Si vous devez protéger vos données, utilisez un outil de chiffrement
comme GPG ou OpenSSL en mode AES avant d'encoder en Base64.

### Le fichier encodé est-il plus grand que l'original ?

Oui, toujours. Le ratio est de 4/3 (environ 33 % de plus). Un fichier
de 1 Go donnera un fichier Base64 d'environ 1,33 Go. C'est le coût
de la portabilité universelle.

### Peut-on l'utiliser sur Windows ?

Oui, via WSL (Windows Subsystem for Linux). Installez Ubuntu depuis le
Microsoft Store, lancez-le, et suivez les instructions d'installation
Linux habituelles. La section d'intégration WSL du fichier README principal
détaille la procédure.

### Que se passe-t-il si le processus est interrompu en cours d'encodage ?

Le fichier de sortie sera incomplet et ne pourra pas être décodé
correctement. Il n'y a pas de mécanisme de reprise sur erreur. Si le
processus est interrompu, supprimez le fichier de sortie partiel et
recommencez depuis le début.

### Comment désinstaller b64s ?

```bash
rm -f ~/.local/bin/b64s
rm -rf ~/.t2_state/base64-stream
```

Le script source dans `lib/base64-stream.sh` peut être supprimé ou
conservé selon vos préférences.

---

## Récapitulatif

Après lecture de ce guide, vous savez maintenant :

- Ce qu'est Base64 et comment il transforme des octets en texte lisible.
- Pourquoi les encodeurs classiques posent problème sur les gros fichiers.
- Comment le traitement en flux résout ce problème avec une mémoire constante.
- Comment installer et utiliser `b64s` au quotidien.
- Comment l'intégrer dans vos propres scripts.

Si quelque chose n'est pas clair, n'hésitez pas à ouvrir une issue sur le
dépôt GitHub du projet.

---

## Licence

[MIT](LICENSE)

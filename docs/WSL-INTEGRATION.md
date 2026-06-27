# WSL Integration Guide — base64-chunk-stream

> **English** | [Français](#section-française--guide-dintégration-wsl)

---

## Table of contents

- [Prerequisites](#prerequisites)
- [Step 1 — Identify and launch your Ubuntu distro](#step-1--identify-and-launch-your-ubuntu-distro)
- [Step 2 — Prepare the t2-linux-workbench-laboratory repository](#step-2--prepare-the-t2-linux-workbench-laboratory-repository)
- [Step 3 — Copy the script from macOS to WSL](#step-3--copy-the-script-from-macos-to-wsl)
- [Step 4 — Add the integration block to bootstrap.sh](#step-4--add-the-integration-block-to-bootstrapsh)
- [Step 5 — Run and validate](#step-5--run-and-validate)
- [Troubleshooting](#troubleshooting)

---

## Prerequisites

Before starting, make sure you have completed the macOS validation
phases (phases 1–3 of the main procedure). The script
`lib/base64-stream.sh` must already be present and tested on your
Mac mini M2.

You also need:

- Windows 11 Enterprise with WSL 2 enabled
- Ubuntu 25.10 or 26.04 installed from the Microsoft Store
- PowerShell 7.6+ or Windows Terminal

---

## Step 1 — Identify and launch your Ubuntu distro

Open PowerShell or Windows Terminal and list all installed WSL
distributions:

```powershell
wsl --list --verbose
```

Expected output (example):

```text
  NAME            STATE           VERSION
* Ubuntu-25.10    Stopped         2
  Ubuntu-26.04    Stopped         2
```

Launch the desired distribution by its exact name as shown above:

```powershell
wsl -d Ubuntu-25.10
```

```powershell
wsl -d Ubuntu-26.04
```

> **Note:** The distribution name is case-sensitive and must match
> exactly what `wsl --list --verbose` returns. Once launched, you
> are in a Bash shell inside your Ubuntu environment.

---

## Step 2 — Prepare the t2-linux-workbench-laboratory repository

The `t2-linux-workbench-laboratory` repository is your WSL bootstrap
environment. It initialises and configures your Ubuntu sessions.

### Expected structure

```text
t2-linux-workbench-laboratory/
├── bootstrap.sh      # Main initialisation script
├── lib/              # Module directory — will contain base64-stream.sh
└── README.md         # Lab documentation
```

### Create the lib/ directory if it does not exist

```bash
mkdir -p ~/t2-linux-workbench-laboratory/lib
```

### Ensure REPO_ROOT is defined in bootstrap.sh

Open `bootstrap.sh` and check whether the variable `REPO_ROOT` is
defined near the top. If it is not, add this line as the very first
line of the script (after the shebang):

```bash
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
```

To check whether it is already there:

```bash
head -5 ~/t2-linux-workbench-laboratory/bootstrap.sh
```

If `REPO_ROOT` is missing, insert it on line 2 (after the shebang):

```bash
sed -i '2i REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"' \
    ~/t2-linux-workbench-laboratory/bootstrap.sh
```

---

## Step 3 — Copy the script from macOS to WSL

First, find your WSL machine's IP address from inside WSL:

```bash
hostname -I | awk '{print $1}'
```

Then, from your Mac mini M2 terminal:

```bash
scp ~/dev/base64-chunk-stream/lib/base64-stream.sh \
    user@WSL_IP:~/t2-linux-workbench-laboratory/lib/
```

Replace `user` with your Ubuntu username and `WSL_IP` with the
IP address returned above.

Verify the file arrived correctly in WSL:

```bash
ls -lh ~/t2-linux-workbench-laboratory/lib/base64-stream.sh
```

Expected output:

```text
-rwxr-xr-x 1 user user 2.1K Jan 01 00:00 base64-stream.sh
```

If the file is not executable, fix it:

```bash
chmod +x ~/t2-linux-workbench-laboratory/lib/base64-stream.sh
```

---

## Step 4 — Add the integration block to bootstrap.sh

In WSL, append the following block to `bootstrap.sh`:

```bash
cd ~/t2-linux-workbench-laboratory

cat >> bootstrap.sh << 'EOF'

# --- base64-stream module ---
if [[ -f "${REPO_ROOT}/lib/base64-stream.sh" ]]; then
    export _T2_SOURCE_MODE=1
    source "${REPO_ROOT}/lib/base64-stream.sh"
    unset _T2_SOURCE_MODE

    b64s::install

    if command -v b64s >/dev/null 2>&1; then
        b64s --self-test || {
            echo "[T2] base64-stream validation failed — abort" >&2
            exit 1
        }
    else
        echo "[T2] b64s not found after install — abort" >&2
        exit 1
    fi
else
    echo "[T2] lib/base64-stream.sh missing" >&2
fi
EOF
```

Also make sure `~/.local/bin` is in your WSL `PATH`. Add this line
to `~/.bashrc` if it is not already there:

```bash
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc
```

---

## Step 5 — Run and validate

```bash
cd ~/t2-linux-workbench-laboratory
./bootstrap.sh
```

Expected output:

```text
[T2:base64-stream] module charge (source)
[T2:base64-stream] auto-test en cours...
[T2:base64-stream] ok auto-test PASSED
[T2:base64-stream] ok installe -> /home/user/.local/bin/b64s
```

Final integrity check:

```bash
b64s --self-test && echo "WSL INTEGRITY OK"
```

---

## Troubleshooting

### b64s: command not found after install

`~/.local/bin` is not in your `PATH`. Run:

```bash
export PATH="$HOME/.local/bin:$PATH"
```

Add the line above to `~/.bashrc` to make it permanent.

### Permission denied on base64-stream.sh

```bash
chmod +x ~/t2-linux-workbench-laboratory/lib/base64-stream.sh
```

### realpath: command not found

`realpath` is not available on all systems. Install it:

```bash
sudo apt-get install -y coreutils
```

### scp connection refused from macOS

WSL does not expose SSH by default. Two solutions:

Install and start the SSH server in WSL:

```bash
sudo apt-get install -y openssh-server
sudo service ssh start
```

Alternatively, copy the file through the Windows shared filesystem
from PowerShell:

```powershell
Copy-Item `
  "C:\Users\bbrod\Projets\base64-chunk-stream\lib\base64-stream.sh" `
  "\\wsl$\Ubuntu-25.10\home\user\t2-linux-workbench-laboratory\lib\"
```

---

## Section française — Guide d'intégration WSL

> [English](#wsl-integration-guide--base64-chunk-stream) | **Français**

---

### Table des matières (FR)

- [Prérequis](#prérequis)
- [Étape 1 — Identifier et lancer votre distribution Ubuntu](#étape-1--identifier-et-lancer-votre-distribution-ubuntu)
- [Étape 2 — Préparer le dépôt t2-linux-workbench-laboratory](#étape-2--préparer-le-dépôt-t2-linux-workbench-laboratory)
- [Étape 3 — Copier le script depuis macOS vers WSL](#étape-3--copier-le-script-depuis-macos-vers-wsl)
- [Étape 4 — Ajouter le bloc d'intégration dans bootstrap.sh](#étape-4--ajouter-le-bloc-dintégration-dans-bootstrapsh)
- [Étape 5 — Exécuter et valider](#étape-5--exécuter-et-valider)
- [Résolution de problèmes](#résolution-de-problèmes)

---

### Prérequis

Avant de commencer, assurez-vous d'avoir terminé les phases de
validation macOS (phases 1 à 3 de la procédure principale). Le script
`lib/base64-stream.sh` doit déjà être présent et testé sur votre
Mac mini M2.

Vous avez également besoin de :

- Windows 11 Enterprise avec WSL 2 activé
- Ubuntu 25.10 ou 26.04 installé depuis le Microsoft Store
- PowerShell 7.6+ ou Windows Terminal

---

### Étape 1 — Identifier et lancer votre distribution Ubuntu

Ouvrez PowerShell ou Windows Terminal et listez toutes les
distributions WSL installées :

```powershell
wsl --list --verbose
```

Sortie attendue (exemple) :

```text
  NAME            STATE           VERSION
* Ubuntu-25.10    Stopped         2
  Ubuntu-26.04    Stopped         2
```

Lancez la distribution souhaitée en utilisant son nom exact :

```powershell
wsl -d Ubuntu-25.10
```

```powershell
wsl -d Ubuntu-26.04
```

> **Note :** Le nom de la distribution est sensible à la casse et
> doit correspondre exactement à ce que retourne
> `wsl --list --verbose`. Une fois lancée, vous vous trouvez dans un
> shell Bash à l'intérieur de votre environnement Ubuntu.

---

### Étape 2 — Préparer le dépôt t2-linux-workbench-laboratory

Le dépôt `t2-linux-workbench-laboratory` est votre environnement de
bootstrap WSL. Il initialise et configure vos sessions Ubuntu.

#### Structure attendue

```text
t2-linux-workbench-laboratory/
├── bootstrap.sh      # Script d'initialisation principal
├── lib/              # Répertoire des modules
└── README.md         # Documentation du lab
```

#### Créer le répertoire lib/ s'il n'existe pas

```bash
mkdir -p ~/t2-linux-workbench-laboratory/lib
```

#### S'assurer que REPO_ROOT est défini dans bootstrap.sh

Vérifiez si la variable `REPO_ROOT` est définie en tête du fichier :

```bash
head -5 ~/t2-linux-workbench-laboratory/bootstrap.sh
```

Si elle est absente, insérez-la à la ligne 2 (après le shebang) :

```bash
sed -i '2i REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"' \
    ~/t2-linux-workbench-laboratory/bootstrap.sh
```

---

### Étape 3 — Copier le script depuis macOS vers WSL

Depuis WSL, récupérez l'adresse IP de votre machine :

```bash
hostname -I | awk '{print $1}'
```

Puis, depuis le terminal macOS :

```bash
scp ~/dev/base64-chunk-stream/lib/base64-stream.sh \
    utilisateur@IP_WSL:~/t2-linux-workbench-laboratory/lib/
```

Remplacez `utilisateur` par votre nom d'utilisateur Ubuntu et
`IP_WSL` par l'adresse retournée ci-dessus.

Vérifiez depuis WSL que le fichier est bien arrivé :

```bash
ls -lh ~/t2-linux-workbench-laboratory/lib/base64-stream.sh
```

Sortie attendue :

```text
-rwxr-xr-x 1 utilisateur utilisateur 2.1K Jan 01 00:00 base64-stream.sh
```

Si le fichier n'est pas exécutable :

```bash
chmod +x ~/t2-linux-workbench-laboratory/lib/base64-stream.sh
```

---

### Étape 4 — Ajouter le bloc d'intégration dans bootstrap.sh

Depuis WSL, ajoutez le bloc suivant à la fin de `bootstrap.sh` :

```bash
cd ~/t2-linux-workbench-laboratory

cat >> bootstrap.sh << 'EOF'

# --- Module base64-stream ---
if [[ -f "${REPO_ROOT}/lib/base64-stream.sh" ]]; then
    export _T2_SOURCE_MODE=1
    source "${REPO_ROOT}/lib/base64-stream.sh"
    unset _T2_SOURCE_MODE

    b64s::install

    if command -v b64s >/dev/null 2>&1; then
        b64s --self-test || {
            echo "[T2] Validation base64-stream echouee — abandon" >&2
            exit 1
        }
    else
        echo "[T2] b64s introuvable apres installation — abandon" >&2
        exit 1
    fi
else
    echo "[T2] lib/base64-stream.sh manquant" >&2
fi
EOF
```

Assurez-vous que `~/.local/bin` est dans votre `PATH` WSL :

```bash
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc
```

---

### Étape 5 — Exécuter et valider

```bash
cd ~/t2-linux-workbench-laboratory
./bootstrap.sh
```

Sortie attendue :

```text
[T2:base64-stream] module charge (source)
[T2:base64-stream] auto-test en cours...
[T2:base64-stream] ok auto-test PASSED
[T2:base64-stream] ok installe -> /home/utilisateur/.local/bin/b64s
```

Vérification finale :

```bash
b64s --self-test && echo "WSL INTEGRITY OK"
```

---

### Résolution de problèmes

#### b64s : commande introuvable après installation

`~/.local/bin` n'est pas dans votre `PATH`. Exécutez :

```bash
export PATH="$HOME/.local/bin:$PATH"
```

Ajoutez cette ligne dans `~/.bashrc` pour la rendre permanente.

#### Permission refusée sur base64-stream.sh

```bash
chmod +x ~/t2-linux-workbench-laboratory/lib/base64-stream.sh
```

#### realpath : commande introuvable

```bash
sudo apt-get install -y coreutils
```

#### Connexion scp refusée depuis macOS

WSL n'expose pas SSH par défaut. Deux solutions :

Installer et démarrer le serveur SSH dans WSL :

```bash
sudo apt-get install -y openssh-server
sudo service ssh start
```

Copier le fichier via le système de fichiers partagé Windows,
depuis PowerShell :

```powershell
Copy-Item `
  "C:\Users\bbrod\Projets\base64-chunk-stream\lib\base64-stream.sh" `
  "\\wsl$\Ubuntu-25.10\home\utilisateur\t2-linux-workbench-laboratory\lib\"
```

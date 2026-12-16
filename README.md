# Atelier Solidaire : Symfony, séance 06

Dr Paul Mbilong, L3 Développement, ISMAGI. Suivre les démonstrations et l'exercice des diapositives.

Lire [l'énoncé](ENONCE.md), [l'aide IDE](docs/ide-et-aide-locale.md),
[la remise à zéro](docs/git-et-experimentation.md) et [les preuves de sécurité](docs/securite-client.md).

Depuis la séance 5, ce dépôt contient un projet **Symfony 8.2** : l'Atelier Solidaire, écrit une seconde fois. Le
code Laravel des séances 1 à 4 reste dans les branches `seance-01` à `seance-04`. La machine Docker ne change pas.

## Installation avec Docker : la « machine » du cours

Deux chemins mènent au même résultat : **Docker** (ci-dessous) ou une **installation PHP locale**
(plus bas). Avec Docker, PHP 8.5, Composer et Git vivent dans une « machine » jetable : **rien
à installer sur Windows**, et tout le monde a exactement le même environnement.

Prérequis : [Docker Desktop](https://www.docker.com/products/docker-desktop/) installé et **lancé**
(attendre qu'il indique « Engine running »), et Git.

### 1. Le vocabulaire, en six mots

| Mot | Ce que c'est | Dans ce TP |
|:--|:--|:--|
| **Image** | un modèle figé, comme un fichier d'installation | `php:8.5-cli` (PHP officiel), puis `tp-laravel:8.5` (notre version, la même pour Laravel et Symfony) |
| **Conteneur** (la « machine ») | l'image **en marche** : un petit ordinateur Linux isolé, qu'on peut détruire et recréer | le service `app` |
| **Dockerfile** | la **recette** qui fabrique l'image : ce qu'on met **dans** la machine | le fichier `Dockerfile` |
| **compose.yaml** | la **fiche de démarrage** : comment lancer la machine (dossiers partagés, ports) | le fichier `compose.yaml` |
| **Volume** | un dossier partagé entre votre ordinateur et la machine, ou un espace de stockage géré par Docker | votre dépôt est partagé ; `vendor/` a son propre volume |
| **Port** | la porte par laquelle votre navigateur parle au serveur de la machine | `8000` |

### 2. Mettre le dépôt à la séance 6, puis démarrer la machine

À la séance 6, **toute la séance** se fait dans ce dépôt : il repart de la fin de la séance 5 (les quatre entités,
leurs migrations, les fixtures et les factories), corrigé compris. Au début de chaque TP, on remet le dépôt à l'état
de la séance : tout le monde a les mêmes fichiers et les mêmes données. **Les modifications faites dans ce dossier
sont effacées** : recopiez d'abord dans votre projet ce que vous voulez garder.

**Le plus simple : le script de séance.** Il fait tout ce qui suit : Git, puis la machine Docker, les paquets,
la base de données et le serveur. Dans le dossier `tp-framework-php`, sur votre ordinateur :

| Votre ordinateur | Commande |
|:--|:--|
| Invite de commandes (cmd) | `seance 06` |
| Windows (PowerShell, ou le terminal de VS Code) | `.\seance.bat 06` |
| macOS et Linux (Terminal) | `./seance.sh 06` |

Le script demande confirmation, efface vos modifications dans ce dossier, puis prépare la machine ; le site est
ensuite sur <http://127.0.0.1:8000>. La séance 6 ajoute trois paquets à ceux de la séance 5 : `composer install`
les installe.

Si votre dépôt est encore à la séance 4, c'est le script de la séance 4 qui s'exécute : il ne connaît que Laravel. Il
affiche deux fois `Could not open input file: artisan`, puis « Le remplissage de la base s'est arrêté sur une
erreur ». Ces messages sont sans conséquence : la base et le serveur de Symfony sont prêts.

Si le port 8000 de votre ordinateur est déjà pris (par la machine d'un autre dossier du cours, ou par un autre
programme), le script indique quel programme le tient et demande « Arrêter ce programme ? (O/N) ». Avec O, il
l'arrête et la machine démarre sur le port 8000. Avec N, la machine démarre sur le premier port libre (8001, 8002…)
et le script affiche l'adresse à ouvrir, par exemple <http://127.0.0.1:8001>. Un programme qu'il ne faut pas arrêter
(Docker lui-même, un service de Windows) n'est jamais arrêté : la machine prend alors un autre port. Pour donner la
réponse d'avance, ajoutez `--arreter` (O) ou `--autre-port` (N) : `.\seance.bat 06 --autre-port`.

Les commandes ci-dessous font la même chose, à la main.

Dans un terminal (PowerShell), sur votre ordinateur :

```bash
# première fois seulement, si vous n'avez pas encore le dépôt
git clone https://github.com/M2P-git/tp-framework-php.git

# à chaque séance : remettre le dépôt à l'état de la séance 6
cd tp-framework-php
git fetch origin
git reset --hard                        # annule les modifications des fichiers du dépôt
git clean -fd                           # supprime les fichiers ajoutés (sauf .env.local, vendor/ et la base)
git switch -C classe origin/seance-06   # la branche « classe » prend le contenu de la séance 6
git reset --hard origin/seance-06
git clean -fd                           # retire ce qui restait de Laravel (storage/, database/...)

docker compose up -d --build   # construit puis démarre « la machine » (1re fois : 1 à 3 min)
docker compose exec app bash   # ouvre un terminal DANS la machine
```

`git clean -nd` montre, sans rien supprimer, ce que `git clean -fd` supprimerait.
Si la machine d'une séance précédente tourne encore, arrêtez-la d'abord avec `docker compose down` (même port 8000).

Le prompt change : vous êtes maintenant **dans la machine**.

```text
PS C:\...\tp-framework-php>   <- votre ordinateur (PowerShell)
root@3f2a9c1b7d4e:/app#    <- la machine (Linux, dossier /app)
```

> **Règle d'or : deux endroits, deux sortes de commandes.**
> Les commandes `docker ...` et `git ...` se tapent **sur votre ordinateur**.
> Les commandes `php ...`, `composer ...` et `php bin/console ...` se tapent **dans la machine**
> (prompt `root@...:/app#`). Si `php` « n'existe pas », vous êtes sur votre ordinateur : lancez
> `docker compose exec app bash`.

### 3. Dans la machine : installer et lancer le TP

À faire une seule fois, dans le terminal de la machine :

```bash
composer install                  # télécharge Symfony et ses paquets dans vendor/ (quelques minutes)
php scripts/prepare.php           # recrée la base SQLite var/data.db : migrations, puis données de démonstration
php scripts/cache-ide.php         # facultatif (3 min) : copie de vendor/ pour « aller à la définition » dans l'éditeur
php -S 0.0.0.0:8000 -t public     # démarre le serveur ; Ctrl+C l'arrête
```

Ouvrir ensuite <http://127.0.0.1:8000> dans le navigateur de votre ordinateur.

- Symfony n'a pas de commande `serve` : le serveur intégré de PHP sert le dossier `public/`, où se trouve `index.php`.
  `0.0.0.0` est **indispensable** : sans lui, le serveur n'écoute que *dans* la machine et votre navigateur n'y
  accède pas.
- Le serveur occupe le terminal tant qu'il tourne. Pour continuer à travailler, ouvrez un **second**
  terminal sur votre ordinateur et tapez `docker compose exec app bash`.
- Séance 6 : **au départ**, la base contient l'atelier de la séance 5 : Nadia (A12, C19), Karim (B07), quatre pièces
  et cinq interventions ; A12 a le numéro 1, C19 le 2, B07 le 3. La page <http://127.0.0.1:8000/atelier> répond
  « Atelier Solidaire : espace des techniciens ». La séance écrit les pages `/machines` et `/personnes`, puis protège
  le site.
- Trois paquets de plus qu'à la séance 5 : `symfony/monolog-bundle` (le journal `var/log/dev.log`),
  `symfony/http-client` (appeler un autre site) et `symfony/rate-limiter` (limiter les essais de connexion).
- `scripts/prepare.php` supprime la base `var/data.db`, puis la recrée : à ne pas lancer sur des données à garder.
  Après une modification des fixtures, c'est lui qu'il faut relancer : `doctrine:fixtures:load` vide les tables,
  mais les numéros continuent (4, 5, 6...), et `/machines/1` répondrait 404.
- La console de Symfony : `php bin/console` liste ses commandes (le rôle d'`artisan` pour Laravel).

### 4. Les commandes Docker du cours (aide-mémoire)

À taper **sur votre ordinateur**, depuis la racine du dépôt.

| Je veux… | Commande |
|:--|:--|
| Construire puis démarrer la machine (1re fois) | `docker compose up -d --build` |
| La redémarrer un autre jour (rien à reconstruire) | `docker compose up -d` |
| Ouvrir un terminal dans la machine | `docker compose exec app bash` |
| Exécuter **une seule** commande, sans ouvrir de terminal | `docker compose exec app php bin/console debug:router` |
| Voir si la machine tourne | `docker compose ps` |
| L'éteindre (vos fichiers restent) | `docker compose down` |
| Reconstruire après avoir modifié le `Dockerfile` | `docker compose up -d --build` |
| **Tout** remettre à zéro, y compris `vendor/` | `docker compose down -v` puis `docker compose up -d --build` et `composer install` |

Attention à `down -v` : le `-v` supprime aussi le volume `vendor`, il faudra relancer
`composer install`. Vos fichiers du dépôt (code, `.env`, base SQLite) ne sont jamais supprimés.

### 5. Comment ça marche

```text
 VOTRE ORDINATEUR (Windows)                     LA MACHINE (conteneur Linux, service « app »)
 ┌──────────────────────────────┐               ┌──────────────────────────────────────┐
 │ tp-framework-php\ (VS Code)  │◄── partagé ──►│ /app          code, .env, var/data.db │
 │                              │               │ /app/vendor   volume (Composer)      │
 │ navigateur                   │               │ php -S 0.0.0.0:8000 -t public        │
 │ http://127.0.0.1:8000        │◄─ port 8000 ─►│                                      │
 └──────────────────────────────┘               └──────────────────────────────────────┘
```

- Votre code, `.env` et la base SQLite (`var/data.db`) sont dans le dossier **partagé** : ils survivent à
  `docker compose down`.
- Le `Dockerfile` et `compose.yaml` sont ceux des séances Laravel : la section 5 à 7 du README de la branche
  `seance-04` les explique ligne à ligne.
- Après un redémarrage de l'ordinateur ou de Docker Desktop, la machine est éteinte :
  `docker compose up -d`, puis relancer le serveur (section 6).

### 6. Le serveur : le voir, l'arrêter, le relancer

Le script de séance lance le serveur **en arrière-plan, dans la machine** : il n'apparaît dans aucune fenêtre.

Sur votre ordinateur, dans le dossier `tp-framework-php` :

| Je veux… | Commande |
|:--|:--|
| savoir s'il tourne | `docker compose exec app pgrep -af "php -S"` (une ligne : il tourne ; aucune : il est arrêté) |
| l'arrêter | `docker compose exec app pkill -f "php -S"` |
| le relancer | `docker compose exec -d app php -S 0.0.0.0:8000 -t public` |
| tout remettre en route | `docker compose restart` (la machine garde son port), puis le relancer |

```text
> docker compose exec app pgrep -af "php -S"
336 php -S 0.0.0.0:8000 -t public
> docker compose exec app pkill -f "php -S"
> docker compose exec app pgrep -af "php -S"
                          (aucune ligne : le serveur est arrêté)
```

- Dans la machine (invite `root@...:/app#`), les mêmes commandes s'écrivent sans `docker compose exec app` :
  `pgrep -af "php -S"`, `pkill -f "php -S"`, ou `php -S 0.0.0.0:8000 -t public`, que `Ctrl+C` arrête.
- Pour un serveur arrêté, **ne relancez pas le script de séance** : il effacerait vos modifications.

#### Si le port 8000 de l'ordinateur est pris

Le port 8000 de l'ordinateur peut être tenu par la machine d'un autre dossier du cours, ou par un autre programme.
Au début de la séance, le script de séance s'en charge (section 2). En cours de travail, ne le relancez
pas (il effacerait vos modifications) : cherchez qui tient le port, ou démarrez la machine sur un autre port.

| Je veux… | Commande |
|:--|:--|
| savoir quelle machine Docker tient le port | `docker ps --filter "publish=8000"`, puis `docker compose down` dans son dossier |
| savoir quel autre programme le tient (Windows) | `netstat -ano \| findstr :8000` : le dernier nombre est le numéro du programme (PID), visible dans le Gestionnaire des tâches, onglet Détails |
| savoir quel autre programme le tient (macOS, Linux) | `lsof -nP -iTCP:8000 -sTCP:LISTEN` |
| démarrer la machine sur le port 8001 (PowerShell) | `$env:APP_PORT=8001; docker compose up -d` |
| démarrer la machine sur le port 8001 (cmd) | `set "APP_PORT=8001" && docker compose up -d` |
| démarrer la machine sur le port 8001 (macOS, Linux) | `APP_PORT=8001 docker compose up -d` |

La page s'ouvre alors sur <http://127.0.0.1:8001>. Dans la machine, le serveur reste sur le port 8000 : seul le port de
l'ordinateur change. `docker compose restart` garde le port de la machine ; `docker compose up -d` sans `APP_PORT` la
remet sur le port 8000.

### 7. Si quelque chose ne va pas

| Message | Cause probable | Que faire |
|:--|:--|:--|
| navigateur : « Ce site est inaccessible. 127.0.0.1 n'autorise pas la connexion. » | la machine est éteinte, ou elle utilise un autre port que 8000 (colonne PORTS de `docker compose ps`) | `docker compose up -d`, puis relancer le serveur (section 6) ; ou ouvrir l'adresse affichée par le script de séance |
| navigateur : « Cette page ne fonctionne pas. 127.0.0.1 n'a envoyé aucune donnée. » | la machine tourne, le serveur est arrêté | relancer le serveur (section 6) |
| `Failed to listen on 0.0.0.0:8000 (reason: Address already in use)` | un serveur tourne déjà dans la machine | rien : ouvrir la page ; pour repartir de zéro, l'arrêter puis le relancer (section 6) |
| « Not Found. The requested resource /atelier was not found on this server. » | serveur lancé sans `-t public` | l'arrêter, puis `php -S 0.0.0.0:8000 -t public` |
| `Failed opening required '/app/vendor/autoload_runtime.php'` | `composer install` pas fait (ou `vendor` supprimé par `down -v`) | `composer install` dans la machine |
| `Dependencies are missing. Try running "composer install".` | même cause, avec `php bin/console` | `composer install` dans la machine |
| `SQLSTATE[HY000]: General error: 1 no such table: ...` | la base n'a pas été créée, ou une migration manque | `php scripts/prepare.php` ; après une nouvelle entité : `make:migration`, puis `doctrine:migrations:migrate` |
| `Could not open input file: artisan` | une commande de Laravel, dans un projet Symfony | `php bin/console ...` |
| `failed to connect to the docker API ... the daemon is running` | Docker Desktop n'est pas lancé | le démarrer, attendre « Engine running », relancer la commande |
| `no configuration file provided: not found` | vous n'êtes pas dans le dossier du dépôt | `cd tp-framework-php` (le dossier qui contient `compose.yaml`) |
| `service "app" is not running` | la machine est éteinte | `docker compose up -d` |
| `Bind for 127.0.0.1:8000 failed: port is already allocated` | le port 8000 de l'ordinateur est pris (machine d'un autre dossier du cours, ou autre programme) | au début de la séance : relancer le script de séance, qui propose d'arrêter ce programme ou de prendre un autre port ; en cours de travail : « Si le port 8000 de l'ordinateur est pris » (section 6) |
| `ports are not available: exposing port TCP 127.0.0.1:8000 -> 127.0.0.1:0: listen tcp4 127.0.0.1:8000: bind: Only one usage of each socket address (protocol/network address/port) is normally permitted.` | le port 8000 de l'ordinateur est pris (machine d'un autre dossier du cours, ou autre programme) | au début de la séance : relancer le script de séance, qui propose d'arrêter ce programme ou de prendre un autre port ; en cours de travail : « Si le port 8000 de l'ordinateur est pris » (section 6) |
| `php: command not found` | vous tapez dans PowerShell, pas dans la machine | `docker compose exec app bash` |

## Installation PHP locale

PHP >= 8.4 avec pdo_sqlite, ctype et iconv, et Composer. Exécuter `composer install`, `php scripts/prepare.php`,
puis `php -S 127.0.0.1:8000 -t public` (ou, avec Symfony CLI, `symfony server:start`). La base est le fichier
`var/data.db` : `DATABASE_URL` dans `.env`. Un réglage propre à votre ordinateur va dans `.env.local`, que Git ignore.

## Périmètre

Symfony 8.2, Doctrine ORM 3.8, application de démonstration, données fictives, serveur de développement.

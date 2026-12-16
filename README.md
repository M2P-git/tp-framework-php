# Atelier Solidaire : Laravel, séance 04

Dr Paul Mbilong, L3 Développement, ISMAGI. Suivre les démonstrations et les exercices des diapositives ; les tests vérifient chaque étape.

Lire [l'énoncé](ENONCE.md), [l'aide IDE](docs/ide-et-aide-locale.md),
[la remise à zéro](docs/git-et-experimentation.md) et [les preuves de sécurité](docs/securite-client.md).

## Installation avec Docker : la « machine » du cours

Deux chemins mènent au même résultat : **Docker** (ci-dessous) ou une **installation PHP locale**
(plus bas). Avec Docker, PHP 8.5, Composer et Git vivent dans une « machine » jetable : **rien
à installer sur Windows**, et tout le monde a exactement le même environnement.

Prérequis : [Docker Desktop](https://www.docker.com/products/docker-desktop/) installé et **lancé**
(attendre qu'il indique « Engine running »), et Git.

### 1. Le vocabulaire, en six mots

| Mot | Ce que c'est | Dans ce TP |
|:--|:--|:--|
| **Image** | un modèle figé, comme un fichier d'installation | `php:8.5-cli` (PHP officiel), puis `tp-laravel:8.5` (notre version) |
| **Conteneur** (la « machine ») | l'image **en marche** : un petit ordinateur Linux isolé, qu'on peut détruire et recréer | le service `app` |
| **Dockerfile** | la **recette** qui fabrique l'image : ce qu'on met **dans** la machine | le fichier `Dockerfile` |
| **compose.yaml** | la **fiche de démarrage** : comment lancer la machine (dossiers partagés, ports) | le fichier `compose.yaml` |
| **Volume** | un dossier partagé entre votre ordinateur et la machine, ou un espace de stockage géré par Docker | votre dépôt est partagé ; `vendor/` a son propre volume |
| **Port** | la porte par laquelle votre navigateur parle au serveur de la machine | `8000` |

### 2. Mettre le dépôt à la séance 4, puis démarrer la machine

À la séance 4, **toute la séance** se fait dans ce dépôt, sur les modèles de l'atelier : les démonstrations et les deux exercices.
Au début de chaque TP, on remet le dépôt à l'état de la séance : tout le monde a les mêmes fichiers et
les mêmes données. **Les modifications faites dans ce dossier sont effacées** : recopiez d'abord dans votre
projet ce que vous voulez garder.

**Le plus simple : le script de séance.** Il fait tout ce qui suit : Git, puis la machine Docker, les paquets,
la base de données et le serveur. Dans le dossier `tp-framework-php`, sur votre ordinateur :

| Votre ordinateur | Commande |
|:--|:--|
| Windows (PowerShell, ou le terminal de VS Code) | `.\seance.bat 04` |
| macOS et Linux (Terminal) | `./seance.sh 04` |

Le script demande confirmation, efface vos modifications dans ce dossier, puis prépare la machine ; le site est
ensuite sur <http://127.0.0.1:8000>. Si votre dépôt date d'avant le script (le fichier n'existe pas encore) :

```bash
git fetch origin
git checkout origin/seance-04 -- seance.bat seance.sh
```

Si le port 8000 de votre ordinateur est déjà pris (par la machine d'un autre dossier du cours, ou par un autre
programme), le script indique quel programme le tient et demande « Arrêter ce programme ? (O/N) ». Avec O, il
l'arrête et la machine démarre sur le port 8000. Avec N, la machine démarre sur le premier port libre (8001, 8002…)
et le script affiche l'adresse à ouvrir, par exemple <http://127.0.0.1:8001>. Un programme qu'il ne faut pas arrêter
(Docker lui-même, un service de Windows) n'est jamais arrêté : la machine prend alors un autre port. Pour donner la
réponse d'avance, ajoutez `--arreter` (O) ou `--autre-port` (N) : `.\seance.bat 04 --autre-port`.

Les commandes ci-dessous font la même chose, à la main.

Dans un terminal (PowerShell), sur votre ordinateur :

```bash
# première fois seulement, si vous n'avez pas encore le dépôt
git clone https://github.com/M2P-git/tp-framework-php.git

# à chaque séance : remettre le dépôt à l'état de la séance 4
cd tp-framework-php
git fetch origin
git reset --hard                        # annule les modifications des fichiers du dépôt
git clean -fd                           # supprime les fichiers ajoutés (sauf .env, vendor/ et la base)
git switch -C classe origin/seance-04   # la branche « classe » prend le contenu de la séance 4
git reset --hard origin/seance-04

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

Que veut dire chaque mot ?

| Morceau | Sens |
|:--|:--|
| `docker compose` | le programme qui lit `compose.yaml` et pilote la machine (**avec un espace** : pas `docker-compose`) |
| `up` | créer la machine si elle n'existe pas, puis la **démarrer** |
| `-d` | *detached* : la machine tourne **en arrière-plan**, votre terminal reste libre |
| `--build` | (re)construire l'image avec le `Dockerfile` avant de démarrer. Long la 1re fois (téléchargement de PHP), quasi instantané ensuite car Docker réutilise ce qu'il a déjà construit |
| `exec` | **exécuter** une commande dans une machine déjà démarrée |
| `app` | le **nom du service** dans `compose.yaml` |
| `bash` | la commande à exécuter : un terminal. `exit` le quitte, **la machine continue de tourner** |

> **Règle d'or : deux endroits, deux sortes de commandes.**
> Les commandes `docker ...` et `git ...` se tapent **sur votre ordinateur**.
> Les commandes `php ...`, `composer ...` et `php artisan ...` se tapent **dans la machine**
> (prompt `root@...:/app#`). Si `php` « n'existe pas », vous êtes sur votre ordinateur : lancez
> `docker compose exec app bash`.

### 3. Dans la machine : installer et lancer le TP

À faire une seule fois, dans le terminal de la machine :

```bash
composer install                              # télécharge Laravel et ses paquets dans vendor/ (quelques minutes)
php scripts/prepare.php                       # crée .env et la base SQLite locale
php artisan key:generate                      # génère la clé secrète de cette application
php scripts/cache-ide.php                     # facultatif (3 min) : copie de vendor/ pour « aller à la définition » dans l'éditeur
php artisan migrate:fresh --seed              # crée les tables et les données fictives (au départ : erreur attendue, voir plus bas)
php artisan test                              # des échecs attendus : voir ENONCE.md, point 1
php artisan serve --host=0.0.0.0 --port=8000  # démarre le serveur ; Ctrl+C l'arrête
```

Ouvrir ensuite <http://127.0.0.1:8000/interventions> dans le navigateur de votre ordinateur.

- `--host=0.0.0.0` est **indispensable** : sans lui, le serveur n'écoute que *dans* la machine et
  votre navigateur n'y accède pas.
- `serve` occupe le terminal tant qu'il tourne. Pour continuer à travailler, ouvrez un **second**
  terminal sur votre ordinateur et tapez `docker compose exec app bash`.
- Les tests en échec sur une base sont attendus jusqu'à correction.
  `migrate:fresh --seed` efface et recrée UNIQUEMENT la BD SQLite locale de ce TP.
  Ne pas utiliser cette commande avec des données à conserver ou en production.
- Séance 4 : la base contient l'atelier de la séance 3 (Nadia, Karim, A12, C19, B07). **Au départ**,
  `php artisan test` donne 1 échec, `FactoryTest` : c'est la première démonstration de la séance (les factories).
  Les tests des deux exercices se lancent par leur chemin : `php artisan test tests/Exercices/Exercice1Test.php`
  et `php artisan test tests/Exercices/ExerciceFinalTest.php`. Connexion : `test@example.com`, mot de passe
  `password`.
- Les tests n'utilisent jamais `database/database.sqlite` : chacun reçoit une base neuve en mémoire
  (voir `tests/TestCase.php` et `phpunit.xml`).

### 4. Les commandes Docker du cours (aide-mémoire)

À taper **sur votre ordinateur**, depuis la racine du dépôt.

| Je veux… | Commande |
|:--|:--|
| Construire puis démarrer la machine (1re fois) | `docker compose up -d --build` |
| La redémarrer un autre jour (rien à reconstruire) | `docker compose up -d` |
| Ouvrir un terminal dans la machine | `docker compose exec app bash` |
| Exécuter **une seule** commande, sans ouvrir de terminal | `docker compose exec app php artisan test` |
| Voir si la machine tourne | `docker compose ps` |
| L'éteindre (vos fichiers restent) | `docker compose down` |
| Reconstruire après avoir modifié le `Dockerfile` | `docker compose up -d --build` |
| **Tout** remettre à zéro, y compris `vendor/` | `docker compose down -v` puis `docker compose up -d --build` et `composer install` |
| Lancer une commande dans une machine **temporaire** (créée puis supprimée), que la machine du cours soit allumée ou non | `docker compose run --rm app php artisan test` |

Attention à `down -v` : le `-v` supprime aussi le volume `vendor`, il faudra relancer
`composer install`. Vos fichiers du dépôt (code, `.env`, base SQLite) ne sont jamais supprimés.

### 5. Le Dockerfile : ce qu'il y a dans la machine

Le `Dockerfile` est lu **de haut en bas** ; chaque instruction ajoute une couche à l'image.

| Instruction | Rôle |
|:--|:--|
| `FROM php:8.5-cli` | point de départ : l'image officielle PHP 8.5 en ligne de commande (SQLite, mbstring, DOM... déjà inclus) |
| `RUN apt-get install ... git unzip curl nano procps` | ajoute des outils Linux : Git, `unzip` (Composer en a besoin), `curl`, `nano`, `ps`/`top` |
| `COPY --from=composer:2 /usr/bin/composer /usr/local/bin/composer` | récupère le programme Composer dans l'image officielle `composer:2` |
| `WORKDIR /app` | dossier de travail de la machine : celui où votre dépôt est partagé |
| `CMD ["sleep", "infinity"]` | commande lancée au démarrage : ne rien faire, pour que la machine **reste allumée** et que `exec` puisse s'y connecter |

On construit l'image **une fois** ; ensuite chaque démarrage de la machine est immédiat.

### 6. compose.yaml : comment on la lance

| Ligne | Rôle |
|:--|:--|
| `services:` / `app:` | la liste des machines ; ici une seule, nommée `app` (le nom qu'on tape dans `exec app`) |
| `build: .` | construire l'image avec le `Dockerfile` du dossier courant |
| `image: tp-laravel:8.5` | le nom donné à l'image construite |
| `working_dir: /app` | dossier où l'on arrive en ouvrant un terminal |
| `init: true`, `tty: true`, `stdin_open: true` | arrêt propre de la machine (`down` en 1 s) et terminal interactif disponible |
| `.:/app` | **dossier partagé** : `.` (votre dépôt) apparaît dans la machine sous `/app`. Éditez dans VS Code, exécutez dans la machine |
| `vendor:/app/vendor` | `vendor/` est stocké dans un **volume Docker** (disque Linux) et non dans votre dossier Windows : bien plus rapide pour Composer |
| `"127.0.0.1:${APP_PORT:-8000}:8000"` | port `ORDINATEUR:MACHINE` : le serveur de la machine (8000) répond sur `http://127.0.0.1:8000`, **depuis votre ordinateur seulement**. `${APP_PORT:-8000}` vaut 8000, sauf si la variable `APP_PORT` donne un autre port de l'ordinateur (section 9) |
| `volumes: vendor:` | déclare le volume nommé utilisé ci-dessus |

### 7. Dockerfile ou compose.yaml : lequel modifier ?

| | **Dockerfile** | **compose.yaml** |
|:--|:--|:--|
| Question posée | « Qu'y a-t-il **dans** la machine ? » | « Comment la **lancer** ? » |
| On y trouve | PHP, Composer, Git, `WORKDIR`, `CMD` | nom du service, dossiers partagés, ports |
| On le modifie pour | installer un outil de plus | changer un port ou un dossier partagé |
| Ensuite | `docker compose up -d --build` | `docker compose up -d` |

On pourrait tout écrire dans une longue commande `docker run`. `compose.yaml` garde ces réglages
dans un fichier lisible et suivi par Git, et `docker compose` les relit à chaque commande.

### 8. Comment ça marche

```text
 VOTRE ORDINATEUR (Windows)                     LA MACHINE (conteneur Linux, service « app »)
 ┌──────────────────────────────┐               ┌──────────────────────────────────────┐
 │ tp-framework-php\ (VS Code)  │◄── partagé ──►│ /app          code, .env, SQLite     │
 │                              │               │ /app/vendor   volume (Composer)      │
 │ navigateur                   │               │ php artisan serve (port 8000)        │
 │ http://127.0.0.1:8000        │◄─ port 8000 ─►│                                      │
 └──────────────────────────────┘               └──────────────────────────────────────┘
```

- Votre code, `.env` et la base SQLite sont dans le dossier **partagé** : ils survivent à
  `docker compose down`.
- Tout ce que vous installez à la main dans la machine **en dehors** de `/app` (par exemple avec
  `apt-get install`) est perdu à `docker compose down`. Pour garder un outil, ajoutez-le au `Dockerfile`.
- Git peut rester sur votre ordinateur (clone, commit, changement de branche) : c'est le plus simple.
  Après un changement de branche, relancez `docker compose up -d --build`, puis `composer install`
  dans la machine si `composer.lock` a changé.
- Après un redémarrage de l'ordinateur ou de Docker Desktop, la machine est éteinte :
  `docker compose up -d`.

### 9. Le serveur : le voir, l'arrêter, le relancer

Le script de séance lance le serveur **en arrière-plan, dans la machine** : il n'apparaît dans aucune fenêtre. Il
compte deux programmes : `php artisan serve`, et `php -S`, qu'il démarre et qui répond au navigateur.

Sur votre ordinateur, dans le dossier `tp-framework-php` :

| Je veux… | Commande |
|:--|:--|
| savoir s'il tourne | `docker compose exec app pgrep -af serve` (deux lignes : il tourne ; aucune : il est arrêté) |
| l'arrêter | `docker compose exec app pkill -f serve` |
| le relancer | `docker compose exec -d app php artisan serve --host=0.0.0.0 --port=8000` |
| tout remettre en route | `docker compose restart` (la machine garde son port), puis le relancer |

```text
> docker compose exec app pgrep -af serve
128 php artisan serve --host=0.0.0.0 --port=8000
136 /usr/local/bin/php -S 0.0.0.0:8000 /app/vendor/laravel/framework/src/Illuminate/Foundation/Console/../resources/server.php
> docker compose exec app pkill -f serve
> docker compose exec app pgrep -af serve
                          (aucune ligne : le serveur est arrêté)
```

- Dans la machine (invite `root@...:/app#`), les mêmes commandes s'écrivent sans `docker compose exec app` :
  `pgrep -af serve`, `pkill -f serve`, ou `php artisan serve --host=0.0.0.0 --port=8000`, que `Ctrl+C` arrête.
- `pkill -f serve` arrête les deux programmes. Avec `pkill -f "artisan serve"`, `php -S` continuerait de répondre.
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

### 10. Si quelque chose ne va pas

| Message | Cause probable | Que faire |
|:--|:--|:--|
| navigateur : « Ce site est inaccessible. 127.0.0.1 n'autorise pas la connexion. » | la machine est éteinte, ou elle utilise un autre port que 8000 (colonne PORTS de `docker compose ps`) | `docker compose up -d`, puis relancer le serveur (section 9) ; ou ouvrir l'adresse affichée par le script de séance |
| navigateur : « Cette page ne fonctionne pas. 127.0.0.1 n'a envoyé aucune donnée. » | la machine tourne, le serveur est arrêté | relancer le serveur (section 9) |
| `Failed to listen on 0.0.0.0:8000 (reason: Address already in use)` | un serveur tourne déjà dans la machine | rien : ouvrir la page ; pour repartir de zéro, l'arrêter puis le relancer (section 9) |
| `Server running on [http://0.0.0.0:8001]` | `--port=8000` oublié alors qu'un serveur tourne déjà : le navigateur n'atteint pas le port 8001 | `Ctrl+C`, puis la commande complète |
| `failed to connect to the docker API ... the daemon is running` | Docker Desktop n'est pas lancé | le démarrer, attendre « Engine running », relancer la commande |
| `no configuration file provided: not found` | vous n'êtes pas dans le dossier du dépôt | `cd tp-framework-php` (le dossier qui contient `compose.yaml`) |
| `service "app" is not running` | la machine est éteinte | `docker compose up -d` |
| `Bind for 127.0.0.1:8000 failed: port is already allocated` | le port 8000 de l'ordinateur est pris (machine d'un autre dossier du cours, ou autre programme) | au début de la séance : relancer le script de séance, qui propose d'arrêter ce programme ou de prendre un autre port ; en cours de travail : « Si le port 8000 de l'ordinateur est pris » (section 9) |
| `ports are not available: exposing port TCP 127.0.0.1:8000 -> 127.0.0.1:0: listen tcp4 127.0.0.1:8000: bind: Only one usage of each socket address (protocol/network address/port) is normally permitted.` | le port 8000 de l'ordinateur est pris (machine d'un autre dossier du cours, ou autre programme) | au début de la séance : relancer le script de séance, qui propose d'arrêter ce programme ou de prendre un autre port ; en cours de travail : « Si le port 8000 de l'ordinateur est pris » (section 9) |
| `Failed opening required '/app/vendor/autoload.php'` | `composer install` pas fait (ou `vendor` supprimé par `down -v`) | `composer install` dans la machine |
| `No application encryption key has been specified` | `key:generate` oublié | `php artisan key:generate` dans la machine |
| `php: command not found` | vous tapez dans PowerShell, pas dans la machine | `docker compose exec app bash` |
| le serveur tourne mais le navigateur n'affiche rien | `serve` lancé sans `--host=0.0.0.0` | l'arrêter (`Ctrl+C`) et le relancer avec la commande complète |
| `composer install` très lent | connexion lente (des centaines de paquets à télécharger) | patienter ; s'il est interrompu, le relancer |

## Installation PHP locale

PHP >= 8.3 avec pdo_sqlite, mbstring, DOM et extensions requises par Composer.
Exécuter `composer install`, copier `.env.example` en `.env`, ajuster `DB_DATABASE`
au chemin ABSOLU de `database/database.sqlite` local, créer le fichier, puis
`php artisan key:generate`, `php artisan migrate:fresh --seed`, `php artisan test`,
`php artisan serve`. Les dépendances sont verrouillées avec platform.php=8.3.0.
Aucun build Node n'est nécessaire : les vues du TP utilisent du CSS simple.

## Périmètre

Laravel 13 et PHPUnit, application de démonstration, données fictives, serveur de développement.
Les comptes de la séance 4 sont annoncés sur la page login, jamais destinés à la production.
Les tests CSRF se font sur le serveur local réel ; le mode Feature les contourne normalement.

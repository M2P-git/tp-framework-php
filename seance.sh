#!/usr/bin/env bash
# ============================================================================================
#  seance.sh : met le dépôt du cours à l'état d'une séance, puis prépare la machine Docker.
#  Pour macOS et Linux. Sous Windows : seance.bat, qui fait la même chose.
#
#  Dans un terminal, dans le dossier du dépôt du cours (tp-framework-php) :
#      ./seance.sh 03            ou      bash seance.sh 03
#
#  ATTENTION : toutes vos modifications DANS CE DOSSIER sont effacées. C'est voulu : toute la classe
#  repart des mêmes fichiers et des mêmes données. Votre propre projet Laravel, dans un autre dossier,
#  n'est pas touché. Gardez ailleurs ce que vous voulez conserver d'un TP.
#  Les fichiers ignorés par Git (.env, vendor, base SQLite) restent ; la base est recréée.
#
#  Options (à écrire après le numéro, dans n'importe quel ordre) :
#      --oui          ne pas demander de confirmation avant d'effacer les modifications ;
#      --arreter      si le port de la machine (8000) est déjà pris, arrêter le programme qui le tient ;
#      --autre-port   si le port 8000 est déjà pris, utiliser le premier port libre entre 8001 et 8099.
#  Sans --arreter ni --autre-port, le script pose la question quand le port est pris (même avec --oui).
#  Exemple : ./seance.sh 04 --oui --autre-port
#
#  Séances 1 à 4 : un projet Laravel ; séances 5 et 6 : un projet Symfony (reconnu à son fichier bin/console).
#  Le script prépare l'un ou l'autre : base de données, puis serveur sur le port 8000 de la machine. Sur votre
#  ordinateur, le site est à http://127.0.0.1:8000, ou sur un autre port si le 8000 était pris : la variable
#  APP_PORT, lue par compose.yaml, ne vaut que pendant ce script (rien n'est écrit dans .env).
# ============================================================================================

arret() {
  echo
  echo "Arrêt du script : $1" >&2
  exit 1
}

# docker compose (Docker récent) ou docker-compose (ancienne installation sous Linux)
choisir_compose() {
  command -v docker >/dev/null 2>&1 || arret "Docker est introuvable : installez Docker Desktop (macOS) ou Docker Engine (Linux)."
  if docker compose version >/dev/null 2>&1; then
    COMPOSE=(docker compose)
  elif command -v docker-compose >/dev/null 2>&1; then
    COMPOSE=(docker-compose)
  else
    arret "Docker Compose est introuvable : installez Docker Desktop, ou le paquet docker-compose-plugin."
  fi
}

demarrer_docker() {
  echo "Docker ne répond pas."
  case "$(uname -s)" in
    Darwin)
      echo "Démarrage de Docker Desktop..."
      open -a Docker 2>/dev/null || arret "Docker Desktop est introuvable : installez-le, puis relancez."
      ;;
    *)
      if docker info 2>&1 | grep -qi "permission denied"; then
        arret "votre compte n'a pas accès à Docker. Tapez : sudo usermod -aG docker \$USER, puis fermez la session et reconnectez-vous."
      fi
      echo "Démarrez Docker (Docker Desktop, ou : sudo systemctl start docker). J'attends..."
      ;;
  esac
  for _ in $(seq 1 60); do
    docker info >/dev/null 2>&1 && return 0
    sleep 3
  done
  arret "Docker ne démarre pas : lancez-le à la main, puis relancez ce script."
}

# Sous Linux, la machine Docker crée ses fichiers (.env, base, logs, fichiers générés par artisan) au nom de root :
# l'étudiant ne pourrait plus les modifier ni les effacer. On les lui rend, avant Git et à la fin.
# Sous macOS (et Windows), Docker Desktop s'en charge déjà.
rendre_fichiers() {
  [ "$(uname -s)" = Linux ] || return 0
  [ -f compose.yaml ] || return 0
  command -v docker >/dev/null 2>&1 || return 0
  docker info >/dev/null 2>&1 || return 0
  choisir_compose
  if "${COMPOSE[@]}" ps --status running --services 2>/dev/null | grep -qx app; then
    "${COMPOSE[@]}" exec -T app sh -c \
      "find /app -path /app/vendor -prune -o ! -user $(id -u) -print0 | xargs -0 -r chown $(id -u):$(id -g)" \
      >/dev/null 2>&1 || true
  fi
}

# ------------------------------------------------------------ ports de l'ordinateur
# La machine publie son port 8000 sur l'ordinateur (compose.yaml : "127.0.0.1:${APP_PORT:-8000}:8000"). Si un autre
# programme tient déjà ce port, docker compose up échoue. Les fonctions ci-dessous trouvent qui le tient, proposent
# de l'arrêter, ou choisissent un autre port pour l'ordinateur (le serveur, dans la machine, reste sur 8000).

# Ports publiés par compose.yaml, côté ordinateur (lignes « published: "8000" » ou « published: 8000 »).
ports_publies() {
  "${COMPOSE[@]}" config 2>/dev/null \
    | sed -n 's/^[[:space:]]*published:[[:space:]]*"\{0,1\}\([0-9][0-9]*\)"\{0,1\}[[:space:]]*$/\1/p' \
    | sort -u
}

# Vrai si un programme écoute sur ce port de l'ordinateur.
port_ecoute() {
  local port="$1"
  (exec 3<>"/dev/tcp/127.0.0.1/$port") 2>/dev/null && return 0
  if command -v lsof >/dev/null 2>&1; then
    lsof -nP -iTCP:"$port" -sTCP:LISTEN -t >/dev/null 2>&1 && return 0
  fi
  if command -v ss >/dev/null 2>&1; then
    [ -n "$(ss -ltnH "sport = :$port" 2>/dev/null)" ] && return 0
  fi
  return 1
}

# Cherche le programme qui écoute sur le port : nom et PID dans TENEUR_NOM et TENEUR_PID (vides si inconnus).
processus_sur_port() {
  local port="$1" sortie
  if command -v lsof >/dev/null 2>&1; then
    sortie="$(lsof +c 0 -nP -iTCP:"$port" -sTCP:LISTEN -Fpc 2>/dev/null)"
    TENEUR_PID="$(printf '%s\n' "$sortie" | sed -n 's/^p//p' | head -n 1)"
    TENEUR_NOM="$(printf '%s\n' "$sortie" | sed -n 's/^c//p' | head -n 1)"
  fi
  if [ -z "$TENEUR_PID" ] && command -v ss >/dev/null 2>&1; then
    sortie="$(ss -ltnpH "sport = :$port" 2>/dev/null)"
    TENEUR_NOM="$(printf '%s\n' "$sortie" | sed -n 's/.*users:(("\([^"]*\)",pid=[0-9]*.*/\1/p' | head -n 1)"
    TENEUR_PID="$(printf '%s\n' "$sortie" | sed -n 's/.*users:(("[^"]*",pid=\([0-9]*\).*/\1/p' | head -n 1)"
  fi
}

# Examine un port. Résultat dans TENEUR_TYPE :
#   libre      personne ne le tient ;
#   projet     un conteneur de ce dossier le tient (docker compose up le reprendra) : il est libre pour nous ;
#   conteneur  un autre conteneur Docker le tient (TENEUR_NOM) ;
#   processus  un programme de l'ordinateur le tient (TENEUR_NOM, TENEUR_PID) ;
#   protege    Docker lui-même ou le système le tient : le script ne l'arrête pas ;
#   inconnu    il est pris, mais le programme est introuvable (droits insuffisants, outil absent).
examiner_port() {
  local port="$1" exclus id nom ports
  TENEUR_TYPE=libre; TENEUR_NOM=""; TENEUR_PID=""
  # Conteneurs de ce dossier (même projet Docker Compose) : s'ils tiennent le port, il est à nous.
  exclus=" $("${COMPOSE[@]}" ps -aq 2>/dev/null | cut -c1-12 | tr '\n' ' ') "
  # Le motif « :8000-> » ne reconnaît pas « :18000-> ».
  while read -r id nom ports; do
    case "$ports" in *":$port->"*) ;; *) continue ;; esac
    case "$exclus" in *" ${id:0:12} "*) TENEUR_TYPE=projet; return 0 ;; esac
    TENEUR_TYPE=conteneur; TENEUR_NOM="$nom"
    return 0
  done < <(docker ps --format '{{.ID}} {{.Names}} {{.Ports}}' 2>/dev/null)
  port_ecoute "$port" || return 0
  TENEUR_TYPE=inconnu
  processus_sur_port "$port"
  [ -n "$TENEUR_PID" ] || return 0
  TENEUR_TYPE=processus
  case "$TENEUR_NOM" in
    com.docke*|com.docker*|Docker*|docker*|vpnkit*|wslrelay*|rootlessport*|systemd*|launchd*) TENEUR_TYPE=protege ;;
  esac
  [ "$TENEUR_PID" = 1 ] && TENEUR_TYPE=protege
  return 0
}

# Premier port libre entre 8001 et 8099, en évitant les autres ports publiés par compose.yaml.
port_libre_suivant() {
  local p
  for p in $(seq 8001 8099); do
    case " $PORTS_FIXES " in *" $p "*) continue ;; esac
    examiner_port "$p"
    case "$TENEUR_TYPE" in libre|projet) echo "$p"; return 0 ;; esac
  done
  return 1
}

# Arrête le conteneur ou le programme trouvé par examiner_port.
arreter_teneur() {
  if [ "$TENEUR_TYPE" = conteneur ]; then
    echo "Arrêt du conteneur $TENEUR_NOM..."
    docker stop "$TENEUR_NOM" >/dev/null || return 1
  else
    echo "Arrêt du programme $TENEUR_NOM (PID $TENEUR_PID)..."
    kill "$TENEUR_PID" 2>/dev/null || return 1
    sleep 3
    if kill -0 "$TENEUR_PID" 2>/dev/null; then
      kill -9 "$TENEUR_PID" 2>/dev/null || return 1
    fi
  fi
  sleep 1
  return 0
}

# Libère un port, ou le remplace s'il s'agit du port principal (APP_PORT).
#   $1 : le port ; $2 : « oui » si c'est le port principal, que l'on peut changer.
liberer_port() {
  local port="$1" principal="$2" reponse nouveau
  examiner_port "$port"
  case "$TENEUR_TYPE" in libre|projet) return 0 ;; esac

  echo
  case "$TENEUR_TYPE" in
    conteneur) echo "Le port $port est pris par le conteneur Docker $TENEUR_NOM (une autre machine du cours ?)." ;;
    processus) echo "Le port $port est pris par le programme $TENEUR_NOM (PID $TENEUR_PID)." ;;
    protege)   echo "Le port $port est pris par $TENEUR_NOM (PID $TENEUR_PID), qui appartient à Docker ou au système : le script ne l'arrête pas." ;;
    *)         echo "Le port $port est pris par un programme inconnu (le script ne peut pas savoir lequel, ni l'arrêter)." ;;
  esac

  if [ "$TENEUR_TYPE" = conteneur ] || [ "$TENEUR_TYPE" = processus ]; then
    case "$CHOIX_PORT" in
      arreter) reponse=o ;;
      autre)   reponse=n ;;
      *)
        if [ "$principal" = oui ]; then
          printf 'Arrêter ce programme ? (O/N ; N : la machine prendra un autre port) '
        else
          printf 'Arrêter ce programme ? (O/N) '
        fi
        reponse=""
        read -r reponse || true
        [ -t 0 ] || echo   # réponse venue d'un tube : passer à la ligne après la question
        ;;
    esac
    case "$reponse" in
      o|O|oui|Oui|OUI)
        if arreter_teneur; then
          examiner_port "$port"
          case "$TENEUR_TYPE" in libre|projet) echo "Le port $port est libre."; return 0 ;; esac
        fi
        echo "Le port $port est encore pris."
        ;;
    esac
  fi

  [ "$principal" = oui ] || arret "le port $port est nécessaire à la machine du cours et il est pris. Libérez-le (fermez le programme qui le tient), puis relancez."
  nouveau="$(port_libre_suivant)" || arret "aucun port libre entre 8001 et 8099. Fermez un programme qui en utilise un, puis relancez."
  APP_PORT="$nouveau"
  echo "La machine utilisera le port $APP_PORT de votre ordinateur."
}

# Appelée juste avant docker compose up. Exporte APP_PORT, lu par compose.yaml.
verifier_ports() {
  local port
  APP_PORT="${APP_PORT:-8000}"
  PORT_DEMANDE="$APP_PORT"
  export APP_PORT
  PORTS_FIXES=""
  for port in $(ports_publies); do
    [ "$port" = "$PORT_DEMANDE" ] || PORTS_FIXES="$PORTS_FIXES $port"
  done
  liberer_port "$PORT_DEMANDE" oui
  for port in $PORTS_FIXES; do
    liberer_port "$port" non
  done
  export APP_PORT
}

# Lignes ajoutées à l'affichage final quand le port n'est pas 8000.
afficher_port() {
  [ "$APP_PORT" = 8000 ] && return 0
  if [ "$APP_PORT" != "$PORT_DEMANDE" ]; then
    echo "   Le port $PORT_DEMANDE était pris : la machine utilise le port $APP_PORT jusqu'à son arrêt."
  fi
  echo "   Pour la relancer à la main sur ce port : APP_PORT=$APP_PORT docker compose up -d"
}

# Tout le travail est dans une fonction : bash la lit en entier avant de l'exécuter.
# Git peut ainsi remplacer ce fichier pendant qu'il s'exécute, sans rien casser.
principal() {
  local seance="" confirmer=oui arg branche origine reponse
  CHOIX_PORT=""
  for arg in "$@"; do
    case "$arg" in
      -y|--oui|/oui) confirmer=non ;;
      --arreter|/arreter) CHOIX_PORT=arreter ;;
      --autre-port|/autre-port) CHOIX_PORT=autre ;;
      *) seance="$arg" ;;
    esac
  done
  if [ -z "$seance" ]; then
    printf 'Numéro de la séance (par exemple 03) : '
    read -r seance
  fi
  seance="${seance#seance-}"
  case "$seance" in
    "") arret "aucune séance donnée." ;;
    [0-9]) seance="0$seance" ;;
  esac
  branche="seance-$seance"

  # ------------------------------------------------------------ ce dossier est-il le dépôt du cours ?
  command -v git >/dev/null 2>&1 || arret "Git est introuvable (macOS : xcode-select --install ; Linux : sudo apt install git)."
  [ -d .git ] || arret "ce dossier n'est pas un dépôt Git : $(pwd). Placez-vous dans tp-framework-php, puis relancez."
  origine="$(git remote get-url origin 2>/dev/null || true)"
  case "$origine" in
    *M2P-git/tp-framework-php*) ;;
    *) arret "ce dossier n'est pas le dépôt du cours : $(pwd). Rien n'a été modifié." ;;
  esac

  echo "Récupération des séances en ligne..."
  git fetch origin --prune || arret "git fetch a échoué : vérifiez la connexion."
  if ! git rev-parse --verify --quiet "origin/$branche" >/dev/null; then
    echo "La séance $branche n'existe pas en ligne. Séances disponibles :"
    git branch -r --list 'origin/seance-*'
    arret "séance inconnue."
  fi

  # ------------------------------------------------------------ confirmation
  if [ "$confirmer" = oui ]; then
    echo
    echo "Le dossier $(pwd) va passer à la séance $branche."
    echo "Les modifications ci-dessous seront EFFACÉES (aucune ligne : rien à effacer) :"
    git status --short
    echo
    printf 'Continuer ? [o/N] '
    read -r reponse
    case "$reponse" in
      o|O|oui|Oui|OUI) ;;
      *) echo "Annulé : rien n'a été modifié."; exit 0 ;;
    esac
  fi

  # ------------------------------------------------------------ Git : remise à l'état de la séance
  rendre_fichiers
  git reset --hard -q
  git clean -fdq
  git checkout -q -B classe "origin/$branche" || arret "changement de branche impossible."
  git reset --hard -q "origin/$branche"
  # Second nettoyage : des fichiers que la séance précédente ignorait (par exemple storage/ et la base de Laravel,
  # ou var/ de Symfony) ne le sont plus forcément dans celle-ci ; ils sont retirés. Les fichiers que cette séance
  # ignore (.env, vendor, .ide-vendor) restent.
  git clean -fdq
  echo "Dépôt aligné sur $branche."

  if [ ! -f compose.yaml ]; then
    echo
    echo "Cette séance n'utilise pas Docker. Lisez README.md pour commencer."
    exit 0
  fi

  # ------------------------------------------------------------ Docker : la machine du cours
  choisir_compose
  docker info >/dev/null 2>&1 || demarrer_docker
  echo "Démarrage de la machine Docker (la première fois : quelques minutes)..."
  verifier_ports
  "${COMPOSE[@]}" up -d --build || arret "la machine n'a pas démarré. Lisez les messages ci-dessus ; si un port est pris, voyez la section « Si quelque chose ne va pas » du README.md, puis relancez."
  # Le serveur d'une séance précédente peut encore tourner dans la machine : il est arrêté avant d'en lancer un autre.
  # Les crochets ([s]erve, -[S]) empêchent pkill de reconnaître sa propre ligne de commande.
  "${COMPOSE[@]}" exec -T app sh -c "pkill -f 'artisan [s]erve'; pkill -f 'php -[S]'; true"
  echo "Installation des paquets (composer install)..."
  "${COMPOSE[@]}" exec -T app composer install --no-interaction --no-progress || arret "composer install a échoué."
  # Copie de lecture de vendor/ pour l'éditeur (Intelephense, dans VS Code) : sans elle, VS Code souligne en rouge
  # Model, BelongsTo, Fillable... (« Undefined type »), car vendor/ vit dans un volume Docker qu'il ne voit pas.
  # En arrière-plan, et seulement si composer.lock a changé depuis la dernière copie (quelques minutes).
  if [ -f scripts/cache-ide.php ]; then
    echo "Copie de vendor pour VS Code, en arrière-plan (.ide-vendor, quelques minutes la première fois)."
    "${COMPOSE[@]}" exec -d app sh -c \
      'cmp -s composer.lock .ide-vendor/composer.lock || { php scripts/cache-ide.php && cp composer.lock .ide-vendor/composer.lock; }'
  fi
  if [ -f bin/console ]; then
    # Symfony : scripts/prepare.php recrée la base SQLite var/data.db (migrations, puis fixtures). Symfony n'a pas de
    # commande serve : le serveur intégré de PHP sert le dossier public/.
    echo "Base de données de la séance (migrations, puis fixtures)..."
    "${COMPOSE[@]}" exec -T app php scripts/prepare.php || base_en_erreur
    "${COMPOSE[@]}" exec -d app php -S 0.0.0.0:8000 -t public
    rendre_fichiers
    echo
    echo "==============================================================="
    echo " Le dépôt est à la séance $branche (Symfony)."
    echo "   Site de la séance       : http://127.0.0.1:$APP_PORT"
    echo "   Terminal de la machine  : docker compose exec app bash"
    echo "   Console de Symfony      : docker compose exec app php bin/console"
    afficher_port
    echo "==============================================================="
    exit 0
  fi

  # Laravel
  "${COMPOSE[@]}" exec -T app php scripts/prepare.php
  "${COMPOSE[@]}" exec -T app php artisan key:generate
  echo "Base de données de la séance (migrate:fresh --seed)..."
  "${COMPOSE[@]}" exec -T app php artisan migrate:fresh --seed || base_en_erreur
  "${COMPOSE[@]}" exec -d app php artisan serve --host=0.0.0.0 --port=8000
  rendre_fichiers

  echo
  echo "==============================================================="
  echo " Le dépôt est à la séance $branche."
  echo "   Site de la séance       : http://127.0.0.1:$APP_PORT"
  echo "   Terminal de la machine  : docker compose exec app bash"
  echo "   Tests                   : docker compose exec app php artisan test"
  afficher_port
  echo "==============================================================="
  exit 0
}

base_en_erreur() {
  echo
  echo "Le remplissage de la base s'est arrêté sur une erreur. Au départ d'un TP, c'est souvent voulu :"
  echo "l'énoncé vous demande justement de la corriger."
}

# principal() se termine toujours par exit : bash ne relit rien de ce fichier après cette ligne.
principal "$@"

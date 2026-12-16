@echo off
rem ============================================================================================
rem  seance.bat : met le depot du cours a l'etat d'une seance, puis prepare la machine Docker.
rem
rem  Sur votre ordinateur, dans le dossier du depot du cours (tp-framework-php) :
rem      .\seance.bat 03            depuis PowerShell ou le terminal de VS Code
rem      seance 03                  depuis l'invite de commandes (cmd)
rem      double-clic                le script demande le numero de la seance
rem
rem  ATTENTION : toutes vos modifications DANS CE DOSSIER sont effacees. C'est voulu : toute la classe
rem  repart des memes fichiers et des memes donnees. Votre propre projet Laravel, dans un autre dossier,
rem  n'est pas touche. Gardez ailleurs ce que vous voulez conserver d'un TP.
rem  Les fichiers ignores par Git (.env, vendor, base SQLite) restent ; la base est recreee.
rem
rem  Seances 1 a 4 : un projet Laravel ; seances 5 et 6 : un projet Symfony (reconnu a son fichier bin\console).
rem  Le script prepare l'un ou l'autre : base de donnees, puis serveur sur le port 8000.
rem
rem  Si le port 8000 de l'ordinateur est deja pris (machine d'un autre dossier du cours, autre programme), le script
rem  dit quel programme le tient et demande s'il faut l'arreter ; sinon, la machine prend le premier port libre
rem  (8001, 8002...) et le script affiche l'adresse a ouvrir. Sans question :
rem      seance 04 --arreter        arrete le programme qui tient le port
rem      seance 04 --autre-port     garde ce programme et prend un autre port
rem ============================================================================================
setlocal EnableExtensions

rem Git va remplacer ce fichier pendant qu'il s'execute, et l'invite de commandes lit un .bat au fur et a mesure :
rem le script se recopie donc dans %TEMP%, puis continue depuis cette copie. La copie recoit toujours des fins de
rem ligne Windows (CRLF), meme si Git a ecrit ce fichier avec des fins de ligne LF (depot clone avant l'arrivee du
rem script) : avec LF, des accents et chcp 65001, l'invite de commandes decoupe mal les lignes.
rem Jusqu'a ce bloc compris : ni accent, ni etiquette, ni changement de page de code.
if /i not "%~1"=="--copie" (
  set "SEANCE_SOURCE=%~f0"
  set "SEANCE_COPIE=%TEMP%\seance-cours.bat"
  powershell -NoProfile -ExecutionPolicy Bypass -Command "$t = [IO.File]::ReadAllText($env:SEANCE_SOURCE) -replace '\r?\n', ([char]13 + [char]10); [IO.File]::WriteAllText($env:SEANCE_COPIE, $t, (New-Object Text.UTF8Encoding $false))" >nul 2>&1 || copy /y "%~f0" "%TEMP%\seance-cours.bat" >nul
  "%TEMP%\seance-cours.bat" --copie %*
)
set "SEANCE_PS=%~f0"
shift
chcp 65001 >nul

rem ---------------------------------------------------------------- la seance demandee
rem Arguments, dans n'importe quel ordre : le numero de la seance, /oui (pas de confirmation avant d'effacer),
rem --arreter ou --autre-port (reponse donnee d'avance si le port est pris).
set "SEANCE="
set "CONFIRMER=oui"
set "SEANCE_PORT_MODE="
:arguments
if "%~1"=="" goto :arguments_lus
if /i "%~1"=="/oui" (set "CONFIRMER=non") else if /i "%~1"=="--oui" (set "CONFIRMER=non") else if /i "%~1"=="--arreter" (set "SEANCE_PORT_MODE=arreter") else if /i "%~1"=="--autre-port" (set "SEANCE_PORT_MODE=autre") else set "SEANCE=%~1"
shift
goto :arguments
:arguments_lus
if "%SEANCE%"=="" set /p "SEANCE=Numéro de la séance (par exemple 03) : "
set "SEANCE=%SEANCE:seance-=%"
if "%SEANCE%"=="" goto :erreur
if "%SEANCE:~1%"=="" set "SEANCE=0%SEANCE%"
set "BRANCHE=seance-%SEANCE%"

rem ---------------------------------------------------------------- ce dossier est-il le depot du cours ?
where git >nul 2>&1 || (echo Git est introuvable : installez Git pour Windows, puis relancez. & goto :erreur)
if not exist ".git" (
  echo Ce dossier n'est pas un dépôt Git : %CD%
  echo Ouvrez le dossier tp-framework-php, puis relancez.
  goto :erreur
)
set "ORIGINE="
for /f "delims=" %%u in ('git remote get-url origin 2^>nul') do set "ORIGINE=%%u"
echo(%ORIGINE%| findstr /i /c:"M2P-git/tp-framework-php" >nul || (
  echo Ce dossier n'est pas le dépôt du cours : %CD%
  echo Rien n'a été modifié. Ce script ne s'utilise que dans tp-framework-php.
  goto :erreur
)

echo Récupération des séances en ligne...
git fetch origin --prune || goto :erreur
git rev-parse --verify --quiet "origin/%BRANCHE%" >nul || (
  echo La séance %BRANCHE% n'existe pas en ligne. Séances disponibles :
  git branch -r --list "origin/seance-*"
  goto :erreur
)

rem ---------------------------------------------------------------- confirmation
if "%CONFIRMER%"=="oui" (
  echo.
  echo Le dossier %CD% va passer à la séance %BRANCHE%.
  echo Les modifications ci-dessous seront EFFACÉES ^(aucune ligne : rien à effacer^) :
  git status --short
  echo.
  choice /c ON /n /m "Continuer ? [O/N] "
  if errorlevel 2 goto :annule
)

rem ---------------------------------------------------------------- Git : remise a l'etat de la seance
git reset --hard -q
git clean -fdq
git checkout -q -B classe "origin/%BRANCHE%" || goto :erreur
git reset --hard -q "origin/%BRANCHE%"
rem Second nettoyage : des fichiers que la seance precedente ignorait (par exemple storage\ et la base de Laravel,
rem ou var\ de Symfony) ne le sont plus forcement dans celle-ci ; ils sont retires. Les fichiers que cette seance
rem ignore (.env, vendor, .ide-vendor) restent.
git clean -fdq
echo Dépôt aligné sur %BRANCHE%.

if not exist "compose.yaml" (
  echo.
  echo Cette séance n'utilise pas Docker. Lisez README.md pour commencer.
  goto :fin
)

rem ---------------------------------------------------------------- Docker : la machine du cours
docker info >nul 2>&1 || call :demarrer_docker || goto :erreur
call :verifier_ports || goto :erreur
echo Démarrage de la machine Docker ^(la première fois : quelques minutes^)...
docker compose up -d --build || (
  echo La machine n'a pas démarré. Si le message parle d'un port ^(« ports are not available »,
  echo « port is already allocated »^), relancez ce script : il propose d'arrêter le programme qui tient
  echo le port, ou de prendre un autre port. Voir aussi README.md, « Si quelque chose ne va pas ».
  goto :erreur
)
rem Le serveur d'une seance precedente peut encore tourner dans la machine : il est arrete avant d'en lancer un autre.
rem Les crochets ([s]erve, -[S]) empechent pkill de reconnaitre sa propre ligne de commande.
docker compose exec -T app sh -c "pkill -f 'artisan [s]erve'; pkill -f 'php -[S]'; true"
echo Installation des paquets ^(composer install^)...
docker compose exec -T app composer install --no-interaction --no-progress || goto :erreur
rem Copie de lecture de vendor\ pour l'editeur (Intelephense, dans VS Code) : sans elle, VS Code souligne en rouge
rem Model, BelongsTo, Fillable... (« Undefined type »), car vendor\ vit dans un volume Docker qu'il ne voit pas.
rem En arriere-plan, et seulement si composer.lock a change depuis la derniere copie (environ 3 minutes).
if exist "scripts\cache-ide.php" (
  echo Copie de vendor pour VS Code, en arriere-plan ^(.ide-vendor, environ 3 minutes la premiere fois^).
  docker compose exec -d app sh -c "cmp -s composer.lock .ide-vendor/composer.lock || { php scripts/cache-ide.php && cp composer.lock .ide-vendor/composer.lock; }"
)
if exist "bin\console" goto :symfony

rem ---------------------------------------------------------------- Laravel : base et serveur
docker compose exec -T app php scripts/prepare.php
docker compose exec -T app php artisan key:generate
echo Base de données de la séance ^(migrate:fresh --seed^)...
docker compose exec -T app php artisan migrate:fresh --seed
if errorlevel 1 call :base_en_erreur
docker compose exec -d app php artisan serve --host=0.0.0.0 --port=8000

echo.
echo ===============================================================
echo  Le dépôt est à la séance %BRANCHE%.
echo    Site de la séance       : http://127.0.0.1:%APP_PORT%
echo    Terminal de la machine  : docker compose exec app bash
echo    Tests                   : docker compose exec app php artisan test
call :autre_port_rappel
echo ===============================================================
goto :fin

rem ---------------------------------------------------------------- Symfony : base et serveur
rem scripts\prepare.php recree la base SQLite var\data.db : migrations, puis fixtures. Symfony n'a pas de commande
rem serve : le serveur integre de PHP sert le dossier public\.
:symfony
echo Base de données de la séance ^(migrations, puis fixtures^)...
docker compose exec -T app php scripts/prepare.php
if errorlevel 1 call :base_en_erreur
docker compose exec -d app php -S 0.0.0.0:8000 -t public

echo.
echo ===============================================================
echo  Le dépôt est à la séance %BRANCHE% ^(Symfony^).
echo    Site de la séance       : http://127.0.0.1:%APP_PORT%
echo    Terminal de la machine  : docker compose exec app bash
echo    Console de Symfony      : docker compose exec app php bin/console
call :autre_port_rappel
echo ===============================================================
goto :fin

rem ---------------------------------------------------------------- port de l'ordinateur deja pris ?
rem La verification est ecrite en PowerShell, dans la derniere partie de ce fichier : elle est recopiee
rem dans %TEMP%\seance-ports.ps1, puis executee. Son code de sortie est le port a utiliser (8000, ou 8001, 8002...
rem si 8000 est pris et que l'on garde le programme qui le tient), ou 1 si le script doit s'arreter.
rem compose.yaml lit ce port dans la variable APP_PORT : "127.0.0.1:${APP_PORT:-8000}:8000".
:verifier_ports
set "PORT_VOULU=8000"
if defined APP_PORT set "PORT_VOULU=%APP_PORT%"
del "%TEMP%\seance-ports.ps1" >nul 2>&1
powershell -NoProfile -ExecutionPolicy Bypass -Command "$s = [IO.File]::ReadAllText($env:SEANCE_PS, [Text.Encoding]::UTF8); $t = $s.Substring($s.IndexOf('#PORTS' + '-PS')); [IO.File]::WriteAllText($env:TEMP + '\seance-ports.ps1', $t, (New-Object Text.UTF8Encoding $true))" <nul >nul 2>&1
if not exist "%TEMP%\seance-ports.ps1" (
  echo Vérification des ports impossible : la machine démarre sur le port 8000.
  set "APP_PORT=8000"
  exit /b 0
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%TEMP%\seance-ports.ps1"
set "CODE_PORT=%errorlevel%"
if %CODE_PORT% LSS 1024 exit /b 1
set "APP_PORT=%CODE_PORT%"
exit /b 0

:autre_port_rappel
if "%APP_PORT%"=="%PORT_VOULU%" exit /b 0
echo.
echo  Le port %PORT_VOULU% était pris : la machine utilise le port %APP_PORT% jusqu'à son arrêt
echo  ^(docker compose restart le garde^). Pour la relancer vous-même sur ce port :
echo    PowerShell : $env:APP_PORT=%APP_PORT%; docker compose up -d
echo    cmd        : set "APP_PORT=%APP_PORT%" ^&^& docker compose up -d
exit /b 0

:base_en_erreur
echo.
echo Le remplissage de la base s'est arrêté sur une erreur. Au départ d'un TP, c'est souvent voulu :
echo l'énoncé vous demande justement de la corriger.
exit /b 0

:demarrer_docker
echo Docker ne répond pas : démarrage de Docker Desktop...
if exist "%ProgramFiles%\Docker\Docker\Docker Desktop.exe" start "" "%ProgramFiles%\Docker\Docker\Docker Desktop.exe"
for /l %%i in (1,1,60) do (
  docker info >nul 2>&1 && exit /b 0
  timeout /t 3 /nobreak >nul
)
echo Docker Desktop ne démarre pas : lancez-le à la main, puis relancez ce script.
exit /b 1

:annule
echo Annulé : rien n'a été modifié.
goto :fin

:erreur
echo.
echo Arrêt du script.
if not defined SEANCE_SANS_PAUSE pause
endlocal & exit /b 1

:fin
if not defined SEANCE_SANS_PAUSE pause
endlocal & exit /b 0
rem ============================================================================================
rem  Ce qui suit est du PowerShell : l'invite de commandes ne va jamais jusqu'ici (le script s'arrete avant,
rem  par exit /b). :verifier_ports le recopie dans %TEMP%\seance-ports.ps1 a partir de la ligne suivante.
rem ============================================================================================
#PORTS-PS : vérification des ports de l'ordinateur avant « docker compose up » (appelée par seance.bat).
# Code de sortie : le port à donner à APP_PORT (8000, ou un port libre suivant), ou 1 pour arrêter le script.
# Variables lues : SEANCE_PORT_MODE (vide = poser la question ; « arreter » ; « autre »), APP_PORT (port voulu).
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$mode = "$env:SEANCE_PORT_MODE"
$voulu = 8000
if ("$env:APP_PORT" -match '^\d+$') { $voulu = [int]$env:APP_PORT }

# Conteneurs de cette machine (même dossier, ou même COMPOSE_PROJECT_NAME) : s'ils tiennent le port, il est à nous.
$propres = @(docker compose ps -aq 2>$null | Where-Object { $_ })

# Programmes qu'il ne faut jamais arrêter : Docker lui-même et Windows.
$intouchables = '^(com\.docker\..*|Docker Desktop|dockerd|vpnkit.*|wslrelay|wslhost|System|Idle|svchost|lsass|services|wininit)$'

function Trouver-Titulaire([int]$port) {
  # 1. Un conteneur Docker qui publie ce port (motif « :8000-> » dans la colonne Ports)
  foreach ($ligne in @(docker ps --format '{{.ID}}|{{.Names}}|{{.Ports}}' 2>$null)) {
    $id, $nom, $ports = $ligne -split '\|', 3
    if ($ports -match (':' + $port + '->')) {
      if ($propres | Where-Object { $_.StartsWith($id) }) { return @{ Genre = 'propre' } }
      return @{ Genre = 'conteneur'; Nom = $nom; Texte = "le conteneur Docker $nom (sans doute la machine d'un autre dossier du cours)" }
    }
  }
  # 2. Un programme de l'ordinateur qui écoute sur ce port
  $ecoute = @(Get-NetTCPConnection -State Listen -LocalPort $port -ErrorAction SilentlyContinue)
  if ($ecoute.Count -gt 0) {
    $numero = [int]$ecoute[0].OwningProcess
    $proc = Get-Process -Id $numero -ErrorAction SilentlyContinue
    $nom = if ($proc) { $proc.ProcessName } else { 'inconnu' }
    $texte = "le programme $nom (PID $numero)"
    if ($numero -le 4 -or $nom -match $intouchables) {
      return @{ Genre = 'systeme'; Texte = "$texte, qui appartient à Docker ou à Windows et ne doit pas être arrêté" }
    }
    return @{ Genre = 'processus'; Numero = $numero; Nom = $nom; Texte = $texte }
  }
  # 3. Personne n'écoute, mais Windows peut aussi réserver un port : on essaie de l'ouvrir.
  try {
    $essai = New-Object Net.Sockets.TcpListener ([Net.IPAddress]::Loopback), $port
    $essai.ExclusiveAddressUse = $true
    $essai.Start(); $essai.Stop()
    return $null
  } catch {
    return @{ Genre = 'systeme'; Texte = 'Windows (port réservé par le système)' }
  }
}

function Est-Libre([int]$port) {
  $t = Trouver-Titulaire $port
  return ($null -eq $t -or $t.Genre -eq 'propre')
}

function Arreter($t, [int]$port) {
  if ($t.Genre -eq 'conteneur') {
    Write-Host "Arrêt du conteneur $($t.Nom)..."
    docker stop $t.Nom | Out-Null
  } else {
    Write-Host "Arrêt du programme $($t.Nom) (PID $($t.Numero))..."
    try { Stop-Process -Id $t.Numero -Force -ErrorAction Stop }
    catch { Write-Host "Impossible de l'arrêter : $($_.Exception.Message)" }
  }
  for ($i = 0; $i -lt 20; $i++) {
    if (Est-Libre $port) { return $true }
    Start-Sleep -Milliseconds 500
  }
  return $false
}

function Demander([string]$question) {
  Write-Host -NoNewline "$question (O/N) "
  $r = [Console]::In.ReadLine()
  if ($null -eq $r) { Write-Host ''; return $false }
  return ($r.Trim() -match '^(o|oui|y|yes)$')
}

# Ports publiés par compose.yaml (côté ordinateur), avec le port voulu pour APP_PORT
$env:APP_PORT = "$voulu"
$publies = @(docker compose config 2>$null | Select-String 'published:\s*"?(\d+)"?' |
  ForEach-Object { [int]$_.Matches[0].Groups[1].Value } | Sort-Object -Unique)
if ($publies.Count -eq 0) { $publies = @($voulu) }

$port = $voulu
foreach ($p in $publies) {
  $t = Trouver-Titulaire $p
  if ($null -eq $t -or $t.Genre -eq 'propre') { continue }
  Write-Host ''
  Write-Host "Le port $p de l'ordinateur est déjà pris par $($t.Texte)."
  $arreter = $false
  if ($t.Genre -ne 'systeme') {
    if ($mode -eq 'arreter') { $arreter = $true }
    elseif ($mode -eq 'autre') { $arreter = $false }
    else { $arreter = Demander 'Arrêter ce programme ?' }
  }
  if ($arreter -and (Arreter $t $p)) { Write-Host "Le port $p est libre."; continue }
  if ($p -ne $voulu) {
    Write-Host "Ce port est fixé dans compose.yaml : libérez-le, puis relancez ce script."
    exit 1
  }
  # On garde ce programme : la machine prend le premier port libre suivant.
  $port = 0
  for ($q = $voulu + 1; $q -le $voulu + 99; $q++) {
    if ($publies -contains $q) { continue }
    if (Est-Libre $q) { $port = $q; break }
  }
  if ($port -eq 0) { Write-Host "Aucun port libre entre $($voulu + 1) et $($voulu + 99)."; exit 1 }
  Write-Host "La machine démarre sur le port $port : le site sera sur http://127.0.0.1:$port"
}
exit $port

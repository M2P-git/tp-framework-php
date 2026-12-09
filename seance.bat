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
shift
chcp 65001 >nul

rem ---------------------------------------------------------------- la seance demandee
set "SEANCE=%~1"
set "CONFIRMER=oui"
if /i "%~1"=="/oui" (set "SEANCE=%~2" & set "CONFIRMER=non")
if /i "%~2"=="/oui" set "CONFIRMER=non"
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
echo Démarrage de la machine Docker ^(la première fois : quelques minutes^)...
docker compose up -d --build || (
  echo Si le port 8000 est déjà pris, une autre machine du cours tourne encore :
  echo arrêtez-la avec docker compose down, dans son dossier, puis relancez.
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
echo    Site de la séance       : http://127.0.0.1:8000
echo    Terminal de la machine  : docker compose exec app bash
echo    Tests                   : docker compose exec app php artisan test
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
echo    Site de la séance       : http://127.0.0.1:8000
echo    Terminal de la machine  : docker compose exec app bash
echo    Console de Symfony      : docker compose exec app php bin/console
echo ===============================================================
goto :fin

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

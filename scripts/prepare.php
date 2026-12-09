<?php
// Base de données de la séance, pour le projet Symfony de l'atelier. Lancé dans la machine par le script de séance
// (seance.bat, seance.sh) ; on peut aussi le lancer soi-même : php scripts/prepare.php
// La base SQLite var/data.db est supprimée, puis recréée : les migrations créent les tables, les fixtures les
// remplissent. Ne pas lancer sur une base dont on veut garder les données.
chdir(dirname(__DIR__));

$base = 'var/data.db';
if (is_file($base)) {
    unlink($base);
}

function console(string $commande): int
{
    echo "> php bin/console $commande\n";
    passthru('php bin/console ' . $commande, $code);

    return $code;
}

// Au début de la séance 5, il n'y a encore aucune migration : rien à exécuter.
if (glob('src/Migrations/*.php') !== []) {
    $code = console('doctrine:migrations:migrate --no-interaction');
    if ($code !== 0) {
        exit($code);
    }
}

$code = console('doctrine:fixtures:load --no-interaction');
if ($code === 0) {
    echo "Base de la séance prête : $base\n";
}

// Passage de la séance 4 (Laravel) à la séance 5 avec l'ancien script de séance : le serveur de Laravel tourne
// encore sur le port 8000, alors que ses fichiers ont disparu. Il est remplacé par le serveur de Symfony. (Le nouveau
// script arrête lui-même les serveurs, puis lance php -S : dans ce cas, rien n'est fait ici.)
exec('pgrep -f "artisan [s]erve"', $sortie, $trouve);
if ($trouve === 0) {
    exec('pkill -f "artisan [s]erve"; pkill -f "php -[S]"; sleep 1');
    exec('nohup php -S 0.0.0.0:8000 -t public > /dev/null 2>&1 &');
    echo "Le serveur de Laravel a été remplacé par celui de Symfony : php -S 0.0.0.0:8000 -t public\n";
}
exit($code);
